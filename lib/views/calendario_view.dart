import 'package:flutter/material.dart';

import '../controllers/booking_repository.dart';
import '../controllers/calendar_manager.dart';
import '../models/barber/barber_model.dart';
import '../models/booking/booking_model.dart';
import '../models/barber/orari_negozio.dart';
import '../models/booking/orario_slot.dart';
import '../models/booking/servizio_service.dart';
import '../models/client/client_model.dart';
import '../theme/app_theme.dart';
import 'widgets/app_background.dart';
import 'widgets/primary_button.dart';
import 'widgets/responsive_body.dart';
import 'widgets/step_label.dart';

/// PASSO 3: barbiere, calendario, fasce orarie e conferma della prenotazione.
/// Gli slot occupati arrivano dal BookingRepository (memoria ora, database poi).
class CalendarioView extends StatefulWidget {
  final ClientModel client;
  final ServizioItem servizio;

  const CalendarioView({
    super.key,
    required this.client,
    required this.servizio,
  });

  @override
  State<CalendarioView> createState() => _CalendarioViewState();
}

class _CalendarioViewState extends State<CalendarioView> {
  // Il CalendarManager ora serve solo a GENERARE gli slot di un giorno (9:00-17:30).
  // Chi è occupato lo dice il repository.
  static final Map<String, CalendarManager> _managers = {};

  late final DateTime _oggi;
  late DateTime _giorno;
  OrarioSlot? _slot;
  String _barbiere = BarberService.barbieri.first.nome;
  Set<String> _occupati =
      {}; // ID degli slot già presi (barbiere e giorno scelti)

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _oggi = DateTime(n.year, n.month, n.day);
    // Il giorno iniziale deve essere un giorno di apertura (se oggi è domenica, lunedì)
    DateTime g = _oggi;
    while (!OrariNegozio.isAperto(g)) {
      g = DateTime(g.year, g.month, g.day + 1);
    }
    _giorno = g;
    _caricaOccupati();
  }

  CalendarManager _managerPer(DateTime g) {
    final chiave = '${g.year}-${g.month}-${g.day}';
    return _managers.putIfAbsent(chiave, () => CalendarManager(g));
  }

  /// Chiede al repository quali slot sono occupati per giorno e barbiere scelti.
  Future<void> _caricaOccupati() async {
    try {
      final ids =
          await BookingRepository.instance.idOccupati(_giorno, _barbiere);
      if (!mounted) return;
      setState(() => _occupati = ids);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Impossibile leggere gli orari. Controlla la connessione.'),
        ),
      );
    }
  }

  /// Uno slot è prenotabile se il servizio scelto ci sta: finisce entro la chiusura,
  /// non invade la pausa pranzo e TUTTI gli slot consecutivi che richiede sono liberi.
  bool _disponibile(DateTime inizio, DateTime adesso) {
    if (inizio.isBefore(adesso)) return false;
    final s = widget.servizio;
    if (!OrariNegozio.rientraInOrario(inizio, s.durataMinuti)) return false;
    final ids = OrarioSlot.creaIds(inizio, _barbiere, s.slotNecessari);
    return ids.every((id) => !_occupati.contains(id));
  }

  String _formatOrario(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  Future<void> _conferma() async {
    final slot = _slot;
    if (slot == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final loc = MaterialLocalizations.of(context);

    final fineStimata =
        slot.dataOra.add(Duration(minutes: widget.servizio.durataMinuti));
    String metodoPagamento = 'contanti';

    final confermato = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.cremaChiaro,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: const Text('Riepilogo prenotazione'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.client.nomeCompleto}\n'
                '${loc.formatFullDate(slot.dataOra)}\n'
                'Dalle ${_formatOrario(slot.dataOra)} alle ${_formatOrario(fineStimata)} con $_barbiere\n\n'
                '${widget.servizio.nome} · € ${widget.servizio.prezzo.toStringAsFixed(2)}',
              ),
              const SizedBox(height: 16),
              const Text(
                'Contanti o Carta?',
                style: TextStyle(
                  color: AppColors.inchiostro,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: metodoPagamento == 'contanti'
                        ? FilledButton(
                            onPressed: () => setDialogState(
                              () => metodoPagamento = 'contanti',
                            ),
                            child: const Text('Contanti'),
                          )
                        : OutlinedButton(
                            onPressed: () => setDialogState(
                              () => metodoPagamento = 'contanti',
                            ),
                            child: const Text('Contanti'),
                          ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: metodoPagamento == 'carta'
                        ? FilledButton(
                            onPressed: () => setDialogState(
                              () => metodoPagamento = 'carta',
                            ),
                            child: const Text('Carta'),
                          )
                        : OutlinedButton(
                            onPressed: () => setDialogState(
                              () => metodoPagamento = 'carta',
                            ),
                            child: const Text('Carta'),
                          ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Annulla'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Conferma'),
            ),
          ],
        ),
      ),
    );

    if (confermato != true || !mounted) return;

    final prenotazione = BookingModel(
      cliente: widget.client,
      servizio: widget.servizio,
      barbiere: _barbiere,
      dataOra: slot.dataOra,
    );

    bool ok;
    try {
      ok = await BookingRepository.instance.crea(prenotazione);
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
              'Prenotazione non riuscita. Controlla la connessione e riprova.'),
        ),
      );
      return;
    }
    if (!mounted) return;

    if (!ok) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Orario appena occupato. Scegline un altro.'),
        ),
      );
      setState(() => _slot = null);
      await _caricaOccupati();
      return;
    }

    final etichettaPagamento =
        metodoPagamento == 'carta' ? 'Carta' : 'Contanti';

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.cremaChiaro,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        icon: const Icon(Icons.check_circle, color: AppColors.oliva, size: 52),
        title: const Text('Prenotazione confermata'),
        content: Text(
          '${widget.client.nomeCompleto}, ti aspettiamo\n'
          '${loc.formatFullDate(slot.dataOra)} dalle ${_formatOrario(slot.dataOra)} alle ${_formatOrario(prenotazione.dataFine)}\n'
          'con $_barbiere\n\n'
          '${widget.servizio.nome} · € ${widget.servizio.prezzo.toStringAsFixed(2)}\n'
          'Pagamento: $etichettaPagamento',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );

    // Torna alla schermata di benvenuto
    navigator.popUntil((route) => route.isFirst);
  }

  Widget _titolo(String testo) => Text(
        testo,
        style: const TextStyle(
          color: AppColors.inchiostro,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      );

  // Riepilogo scuro del servizio scelto
  Widget _riepilogo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.inchiostro,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.content_cut, color: AppColors.pesca),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${widget.servizio.nome} · ${widget.servizio.durataMinuti} min',
              style: const TextStyle(
                color: AppColors.crema,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Text(
            '€ ${widget.servizio.prezzo.toStringAsFixed(2)}',
            style: const TextStyle(
              color: AppColors.pesca,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // Scelta del barbiere: foto e nome
  Widget _selezioneBarbiere() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titolo('Scegli il barbiere'),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final b in BarberService.barbieri)
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _barbiere = b.nome;
                      _slot =
                          null; // gli orari di un barbiere non valgono per l'altro
                    });
                    _caricaOccupati();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: EdgeInsets.only(
                      right: b == BarberService.barbieri.last ? 0 : 12,
                    ),
                    padding: const EdgeInsets.all(12),
                    decoration: AppTheme.card(selected: _barbiere == b.nome),
                    child: Row(
                      children: [
                        ClipOval(
                          child: Image.asset(
                            b.foto,
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const CircleAvatar(
                              radius: 22,
                              backgroundColor: AppColors.crema,
                              child: Icon(
                                Icons.person,
                                color: AppColors.inchiostro,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            b.nome,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.inchiostro,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _sezioneCalendario() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titolo('Scegli il giorno'),
        const SizedBox(height: 12),
        Container(
          decoration: AppTheme.card(),
          child: CalendarDatePicker(
            initialDate: _giorno,
            firstDate: _oggi,
            lastDate:
                DateTime(_oggi.year + 1, 12, 31), // fino a fine anno prossimo
            selectableDayPredicate: OrariNegozio.isAperto,
            onDateChanged: (d) {
              setState(() {
                _giorno = DateTime(d.year, d.month, d.day);
                _slot = null; // cambiando giorno l'orario scelto non vale più
              });
              _caricaOccupati();
            },
          ),
        ),
      ],
    );
  }

  Widget _sezioneOrari() {
    final slots = _managerPer(_giorno).slotList;
    final adesso = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titolo('Scegli l\'orario'),
        const SizedBox(height: 12),
        if (slots.isEmpty)
          const Text(
            'Nessun orario disponibile per questo giorno',
            style: TextStyle(color: AppColors.testoSecondario),
          )
        else
          LayoutBuilder(
            builder: (context, box) {
              final colonne = box.maxWidth >= 420 ? 4 : 3;

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: colonne,
                  childAspectRatio: 2.3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: slots.length,
                itemBuilder: (context, index) {
                  final OrarioSlot slot = slots[index];
                  final selezionato = _slot?.dataOra == slot.dataOra;

                  // Occupato = il suo ID (data, ora, barbiere) è tra quelli presi
                  final libero = _disponibile(slot.dataOra, adesso);

                  return ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      backgroundColor: selezionato
                          ? AppColors.inchiostro
                          : AppColors.cremaChiaro,
                      foregroundColor:
                          selezionato ? AppColors.crema : AppColors.inchiostro,
                      disabledBackgroundColor: AppColors.strisce,
                      disabledForegroundColor: const Color(0xFFB5A59D),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: selezionato
                              ? AppColors.inchiostro
                              : AppColors.linea,
                        ),
                      ),
                    ),
                    onPressed:
                        libero ? () => setState(() => _slot = slot) : null,
                    child: Text(
                      _formatOrario(slot.dataOra),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  );
                },
              );
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('GIORNO E ORARIO')),
        body: ResponsiveBody(
          maxWidth: 1000,
          child: LayoutBuilder(
            builder: (context, box) {
              final largo = box.maxWidth >= 800;

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const StepLabel(corrente: 3, totale: 3),
                    const SizedBox(height: 12),
                    _riepilogo(),
                    const SizedBox(height: 24),
                    _selezioneBarbiere(),
                    const SizedBox(height: 24),
                    if (largo)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _sezioneCalendario()),
                          const SizedBox(width: 24),
                          Expanded(child: _sezioneOrari()),
                        ],
                      )
                    else ...[
                      _sezioneCalendario(),
                      const SizedBox(height: 24),
                      _sezioneOrari(),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
        bottomNavigationBar: PrimaryButton(
          label: 'Conferma prenotazione',
          onPressed: _slot == null ? null : _conferma,
        ),
      ),
    );
  }
}
