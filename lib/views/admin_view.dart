import 'package:flutter/material.dart';

import '../controllers/auth_service.dart';
import '../controllers/booking_repository.dart';
import '../controllers/calendar_manager.dart';
import '../controllers/firestore_booking_repository.dart';
import '../models/barber/barber_model.dart';
import '../models/barber/orari_negozio.dart';
import '../models/booking/booking_model.dart';
import '../models/booking/orario_slot.dart';
import '../theme/app_theme.dart';
import 'servizio_view.dart';
import 'widgets/app_background.dart';
import 'widgets/responsive_body.dart';

/// Area di Jhonne (amministratore): agenda del giorno a griglia.
/// Righe = orari, colonne = barbieri. Toccando una cella occupata si vedono
/// i dati del cliente, il metodo di pagamento e si può spostare (UPDATE) o annullare (DELETE).
/// Legge e scrive tramite il BookingRepository (Firestore).
class AdminView extends StatefulWidget {
  const AdminView({super.key});

  @override
  State<AdminView> createState() => _AdminViewState();
}

class _AdminViewState extends State<AdminView> {
  late DateTime _giorno;
  Map<String, BookingModel> _perId = {}; // ID del primo slot -> prenotazione
  Map<String, BookingModel> _coperti =
      {}; // ID di OGNI slot occupato -> prenotazione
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
        _coperti = {
          for (final p in lista)
            for (final id in p.slotIds) id: p,
        };
        _caricamento = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _perId = {};
        _coperti = {};
        _caricamento = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Non hai i permessi per vedere le prenotazioni: serve il login.'),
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

  FirestoreBookingRepository? get _firestoreRepo {
    final repo = BookingRepository.instance;
    return repo is FirestoreBookingRepository ? repo : null;
  }

  Widget _contatoreVisiteCliente(
    BookingModel p,
    BuildContext dialogContext,
  ) {
    final repo = _firestoreRepo;
    final telefono = p.cliente.telefono.trim();
    if (repo == null || telefono.isEmpty) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<List<BookingModel>>(
      stream: repo.osservaPrenotazioniCliente(telefono),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }
        final visite = snapshot.data!;
        final totale = visite.length;
        final testo = totale == 1 ? '1 visita totale' : '$totale visite totali';

        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            Navigator.of(dialogContext).pop();
            Navigator.of(this.context)
                .push(
                  MaterialPageRoute(
                    builder: (_) => StoricoVisiteView(
                      client: p.cliente,
                      telefono: telefono,
                      repository: repo,
                    ),
                  ),
                )
                .then((_) => _carica());
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.crema,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.linea),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.history,
                  size: 15,
                  color: AppColors.inchiostro,
                ),
                const SizedBox(width: 6),
                Text(
                  testo,
                  style: const TextStyle(
                    color: AppColors.inchiostro,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: AppColors.testoSecondario,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Dettagli della prenotazione toccata, con le azioni
  Future<void> _dettagli(BookingModel p) async {
    final corrente = p.barbiere.toLowerCase();
    MetodoPagamento metodoCorrente = p.metodoPagamento;

    final azione = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.cremaChiaro,
          title:
              Text('${_hhmm(p.dataOra)}–${_hhmm(p.dataFine)} · ${p.barbiere}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${p.cliente.nomeCompleto}\n'
                '${p.cliente.telefono}\n\n'
                '${p.servizio.nome} · € ${p.servizio.prezzo.toStringAsFixed(2)}\n'
                'Pagamento: ${metodoCorrente.etichetta}',
              ),
              const SizedBox(height: 10),
              _contatoreVisiteCliente(p, dialogContext),
              const SizedBox(height: 16),
              const Text(
                'Metodo di pagamento',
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
                    child: metodoCorrente == MetodoPagamento.contanti
                        ? FilledButton(
                            onPressed: null,
                            child: const Text('Contanti'),
                          )
                        : OutlinedButton(
                            onPressed: () {
                              setDialogState(
                                () => metodoCorrente = MetodoPagamento.contanti,
                              );
                              Navigator.of(dialogContext).pop('pag_contanti');
                            },
                            child: const Text('Contanti'),
                          ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: metodoCorrente == MetodoPagamento.carta
                        ? FilledButton(
                            onPressed: null,
                            child: const Text('Carta'),
                          )
                        : OutlinedButton(
                            onPressed: () {
                              setDialogState(
                                () => metodoCorrente = MetodoPagamento.carta,
                              );
                              Navigator.of(dialogContext).pop('pag_carta');
                            },
                            child: const Text('Carta'),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Barbiere',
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
                    child: corrente == 'jhonne'
                        ? FilledButton(
                            onPressed: null,
                            child: const Text('Jhonne'),
                          )
                        : OutlinedButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop('jhonne'),
                            child: const Text('Jhonne'),
                          ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: corrente == 'jacopo'
                        ? FilledButton(
                            onPressed: null,
                            child: const Text('Jacopo'),
                          )
                        : OutlinedButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop('jacopo'),
                            child: const Text('Jacopo'),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(dialogContext).pop('orario'),
                  icon: const Icon(Icons.schedule, size: 18),
                  label: const Text('Cambia orario'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('annulla'),
              child: const Text('Annulla appuntamento'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Chiudi'),
            ),
          ],
        ),
      ),
    );
    if (azione == 'annulla') await _annulla(p);
    if (azione == 'pag_contanti') {
      await _impostaPagamento(p, MetodoPagamento.contanti);
    }
    if (azione == 'pag_carta') {
      await _impostaPagamento(p, MetodoPagamento.carta);
    }
    if (azione == 'jhonne') await _impostaBarbiere(p, 'Jhonne');
    if (azione == 'jacopo') await _impostaBarbiere(p, 'Jacopo');
    if (azione == 'orario') await _sposta(p);
  }

  // UPDATE: aggiorna il metodo di pagamento su Firestore se il repository lo supporta
  Future<void> _impostaPagamento(
    BookingModel p,
    MetodoPagamento nuovoMetodo,
  ) async {
    if (p.metodoPagamento == nuovoMetodo) return;
    final messenger = ScaffoldMessenger.of(context);
    final repo = BookingRepository.instance;

    if (repo is! FirestoreBookingRepository) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Modifica pagamento disponibile solo su Firestore'),
        ),
      );
      return;
    }

    try {
      await repo.aggiornaPagamento(p.slotId, nuovoMetodo);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Pagamento impostato su ${nuovoMetodo.etichetta}'),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Operazione non riuscita')),
      );
    }
    _carica();
  }

  // UPDATE: assegna direttamente a Jhonne o Jacopo allo stesso orario
  Future<void> _impostaBarbiere(BookingModel p, String nuovoBarbiere) async {
    if (p.barbiere.toLowerCase() == nuovoBarbiere.toLowerCase()) return;
    final messenger = ScaffoldMessenger.of(context);

    try {
      final ok = await BookingRepository.instance
          .spostaBarbiere(p.slotId, nuovoBarbiere);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Appuntamento assegnato a $nuovoBarbiere'
                : 'Slot già occupato per $nuovoBarbiere',
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Operazione non riuscita')),
      );
    }
    _carica();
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
    final propri = p.slotIds.toSet();
    final liberi = CalendarManager(p.dataOra).slotList.where((s) {
      if (!OrariNegozio.rientraInOrario(s.dataOra, p.servizio.durataMinuti)) {
        return false;
      }
      final ids =
          OrarioSlot.creaIds(s.dataOra, p.barbiere, p.servizio.slotNecessari);
      return ids.every((id) => !occupati.contains(id) || propri.contains(id));
    }).toList();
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
          content:
              Text(ok ? 'Prenotazione spostata' : 'Orario non disponibile'),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Operazione non riuscita')),
      );
    }
    _carica();
  }

  // Una cella della griglia: occupata (nome, servizio e pagamento) oppure libera
  Widget _cella(DateTime dataOra, String barbiere) {
    final id = OrarioSlot.creaId(dataOra, barbiere);
    final p = _coperti[id];
    final inizio = p != null && p.slotId == id; // prima riga dell'appuntamento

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
              : !inizio
                  ? Center(
                      child: Text(
                        '↳ ${p.cliente.nome}',
                        style: const TextStyle(
                          color: AppColors.pesca,
                          fontSize: 11,
                        ),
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
                          '${p.servizio.nome} · ${p.metodoPagamento.etichetta}',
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
