import 'package:flutter/material.dart';

import '../controllers/auth_service.dart';
import '../controllers/booking_repository.dart';
import '../controllers/calendar_manager.dart';
import '../models/barber/barber_model.dart';
import '../models/barber/orari_negozio.dart';
import '../models/booking/booking_model.dart';
import '../models/booking/orario_slot.dart';
import '../theme/app_theme.dart';
import 'widgets/app_background.dart';
import 'widgets/responsive_body.dart';

/// Area di Jhonne (amministratore): agenda del giorno a griglia.
/// Righe = orari, colonne = barbieri. Toccando una cella occupata si vedono
/// i dati del cliente e si può spostare (UPDATE) o annullare (DELETE).
/// Legge e scrive tramite il BookingRepository (Firestore).
class AdminView extends StatefulWidget {
  const AdminView({super.key});

  @override
  State<AdminView> createState() => _AdminViewState();
}

class _AdminViewState extends State<AdminView> {
  late DateTime _giorno;
  Map<String, BookingModel> _perId = {}; // ID dello slot -> prenotazione
  bool _caricamento = true;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    DateTime g = DateTime(n.year, n.month, n.day);
    while (!OrariNegozio.isAperto(g)) {
      g = DateTime(g.year, g.month, g.day + 1);
    }
    _giorno = g;
    _carica();
  }

  Future<void> _carica() async {
    setState(() => _caricamento = true);
    try {
      final lista =
          await BookingRepository.instance.prenotazioniDelGiorno(_giorno);
      if (!mounted) return;
      setState(() {
        _perId = {for (final p in lista) p.slotId: p};
        _caricamento = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _perId = {};
        _caricamento = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Non hai i permessi per vedere le prenotazioni: serve il login.'),
        ),
      );
    }
  }

  String _hhmm(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  void _cambiaGiorno(int delta) {
    _giorno = DateTime(_giorno.year, _giorno.month, _giorno.day + delta);
    _carica();
  }

  Future<void> _scegliGiorno() async {
    final scelto = await showDatePicker(
      context: context,
      initialDate: _giorno,
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
    );
    if (scelto == null) return;
    _giorno = DateTime(scelto.year, scelto.month, scelto.day);
    _carica();
  }

  // Dettagli della prenotazione toccata, con le azioni
  Future<void> _dettagli(BookingModel p) async {
    final azione = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.cremaChiaro,
        title: Text('${_hhmm(p.dataOra)} · ${p.barbiere}'),
        content: Text(
          '${p.cliente.nomeCompleto}\n'
          '${p.cliente.telefono}\n\n'
          '${p.servizio.nome} · € ${p.servizio.prezzo.toStringAsFixed(2)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('annulla'),
            child: const Text('Annulla appuntamento'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('sposta'),
            child: const Text('Sposta'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Chiudi'),
          ),
        ],
      ),
    );
    if (azione == 'annulla') await _annulla(p);
    if (azione == 'sposta') await _sposta(p);
  }

  // DELETE
  Future<void> _annulla(BookingModel p) async {
    final messenger = ScaffoldMessenger.of(context);

    final conferma = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.cremaChiaro,
        title: const Text('Annullare la prenotazione?'),
        content: Text(
          '${p.cliente.nomeCompleto} · ${_hhmm(p.dataOra)} · ${p.servizio.nome}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sì, annulla'),
          ),
        ],
      ),
    );
    if (conferma != true) return;

    try {
      await BookingRepository.instance.annulla(p.slotId);
      messenger.showSnackBar(
        const SnackBar(content: Text('Prenotazione annullata')),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Operazione non riuscita')),
      );
    }
    _carica();
  }

  // UPDATE: sposta a un altro orario libero dello stesso giorno e barbiere
  Future<void> _sposta(BookingModel p) async {
    final messenger = ScaffoldMessenger.of(context);

    final occupati =
        await BookingRepository.instance.idOccupati(p.dataOra, p.barbiere);
    final liberi = CalendarManager(p.dataOra)
        .slotList
        .where((s) =>
            !occupati.contains(OrarioSlot.creaId(s.dataOra, p.barbiere)))
        .toList();
    if (!mounted) return;

    final nuova = await showDialog<DateTime>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.cremaChiaro,
        title: Text('Sposta ${p.cliente.nome} (${p.barbiere})'),
        content: SizedBox(
          width: double.maxFinite,
          child: liberi.isEmpty
              ? const Text('Nessun orario libero in questo giorno')
              : SingleChildScrollView(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in liberi)
                        ActionChip(
                          label: Text(_hhmm(s.dataOra)),
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(s.dataOra),
                        ),
                    ],
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Chiudi'),
          ),
        ],
      ),
    );
    if (nuova == null) return;

    try {
      final ok = await BookingRepository.instance.sposta(p.slotId, nuova);
      messenger.showSnackBar(
        SnackBar(
          content: Text(ok ? 'Prenotazione spostata' : 'Orario non disponibile'),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Operazione non riuscita')),
      );
    }
    _carica();
  }

  // Una cella della griglia: occupata (nome e servizio) oppure libera
  Widget _cella(DateTime dataOra, String barbiere) {
    final p = _perId[OrarioSlot.creaId(dataOra, barbiere)];

    return Padding(
      padding: const EdgeInsets.all(3),
      child: GestureDetector(
        onTap: p == null ? null : () => _dettagli(p),
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: p == null ? AppColors.cremaChiaro : AppColors.inchiostro,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: p == null ? AppColors.linea : AppColors.inchiostro,
            ),
          ),
          child: p == null
              ? const Center(
                  child: Text(
                    'libero',
                    style: TextStyle(color: Color(0xFFB5A59D), fontSize: 12),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      p.cliente.nomeCompleto,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.crema,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      p.servizio.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.pesca,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _griglia() {
    if (_caricamento) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    // Le righe sono gli slot del giorno (vuote la domenica, senza pausa pranzo)
    final slots = CalendarManager(_giorno).slotList;
    if (slots.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(
          child: Text(
            'Negozio chiuso in questo giorno',
            style: TextStyle(color: AppColors.testoSecondario),
          ),
        ),
      );
    }

    final barbieri = BarberService.barbieri;

    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          // Intestazione: nomi dei barbieri
          Row(
            children: [
              const SizedBox(width: 52),
              for (final b in barbieri)
                Expanded(
                  child: Center(
                    child: Text(
                      b.nome,
                      style: const TextStyle(
                        color: AppColors.inchiostro,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (final s in slots)
            Row(
              children: [
                SizedBox(
                  width: 52,
                  child: Text(
                    _hhmm(s.dataOra),
                    style: const TextStyle(
                      color: AppColors.testoSecondario,
                      fontSize: 12,
                    ),
                  ),
                ),
                for (final b in barbieri)
                  Expanded(child: _cella(s.dataOra, b.nome)),
              ],
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = MaterialLocalizations.of(context);

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('AGENDA'),
          actions: [
            IconButton(
              tooltip: 'Aggiorna',
              icon: const Icon(Icons.refresh),
              onPressed: _carica,
            ),
            IconButton(
              tooltip: 'Esci',
              icon: const Icon(Icons.logout),
              onPressed: () async {
                final navigator = Navigator.of(context);
                await AuthService.esci();
                navigator.pop();
              },
            ),
          ],
        ),
        body: ResponsiveBody(
          maxWidth: 800,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => _cambiaGiorno(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: TextButton(
                        onPressed: _scegliGiorno,
                        child: Text(
                          loc.formatFullDate(_giorno),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.inchiostro,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _cambiaGiorno(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 12, bottom: 8),
                  child: Text(
                    '${_perId.length} appuntamenti',
                    style: const TextStyle(color: AppColors.testoSecondario),
                  ),
                ),
                Container(
                  width: double.infinity,
                  decoration: AppTheme.card(),
                  child: _griglia(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
