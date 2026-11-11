import 'package:flutter/material.dart';

import '../controllers/auth_service.dart';
import '../controllers/booking_repository.dart';
import '../controllers/calendar_manager.dart';
import '../models/barber/barber_model.dart';
import '../models/booking/booking_model.dart';
import '../models/booking/orario_slot.dart';
import '../theme/app_theme.dart';
import 'widgets/app_background.dart';
import 'widgets/responsive_body.dart';

/// Area del barbiere: tabella degli appuntamenti di un giorno, con
/// sposta (UPDATE) e annulla (DELETE). Legge e scrive tramite il BookingRepository.
///
/// ATTENZIONE: per ora è raggiungibile da un pulsante. Prima di pubblicare
/// va protetta con un login (Firebase Authentication), altrimenti i clienti
/// potrebbero vedere i dati degli altri.
class AdminView extends StatefulWidget {
  const AdminView({super.key});

  @override
  State<AdminView> createState() => _AdminViewState();
}

class _AdminViewState extends State<AdminView> {
  late DateTime _giorno;
  String? _filtroBarbiere; // null = tutti
  List<BookingModel> _prenotazioni = [];
  bool _caricamento = true;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _giorno = DateTime(n.year, n.month, n.day);
    _carica();
  }

  Future<void> _carica() async {
    setState(() => _caricamento = true);
    try {
      final lista = await BookingRepository.instance.prenotazioniDelGiorno(
        _giorno,
        barbiere: _filtroBarbiere,
      );
      if (!mounted) return;
      setState(() {
        _prenotazioni = lista;
        _caricamento = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _prenotazioni = [];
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

    await BookingRepository.instance.annulla(p.slotId);
    messenger.showSnackBar(const SnackBar(content: Text('Prenotazione annullata')));
    _carica();
  }

  // UPDATE: sposta a un altro orario libero dello stesso giorno e barbiere
  Future<void> _sposta(BookingModel p) async {
    final messenger = ScaffoldMessenger.of(context);

    final occupati =
        await BookingRepository.instance.idOccupati(p.dataOra, p.barbiere);
    final liberi = CalendarManager(p.dataOra)
        .slotList
        .where((s) => !occupati.contains(OrarioSlot.creaId(s.dataOra, p.barbiere)))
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

    final ok = await BookingRepository.instance.sposta(p.slotId, nuova);
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok ? 'Prenotazione spostata' : 'Orario non disponibile'),
      ),
    );
    _carica();
  }

  Widget _filtri() {
    return Wrap(
      spacing: 8,
      children: [
        ChoiceChip(
          label: const Text('Tutti'),
          selected: _filtroBarbiere == null,
          onSelected: (_) {
            _filtroBarbiere = null;
            _carica();
          },
        ),
        for (final b in BarberService.barbieri)
          ChoiceChip(
            label: Text(b.nome),
            selected: _filtroBarbiere == b.nome,
            onSelected: (_) {
              _filtroBarbiere = b.nome;
              _carica();
            },
          ),
      ],
    );
  }

  Widget _tabella() {
    if (_caricamento) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_prenotazioni.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(
          child: Text(
            'Nessun appuntamento per questo giorno',
            style: TextStyle(color: AppColors.testoSecondario),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingTextStyle: const TextStyle(
          color: AppColors.inchiostro,
          fontWeight: FontWeight.bold,
        ),
        dataTextStyle: const TextStyle(color: AppColors.inchiostro),
        columns: const [
          DataColumn(label: Text('Ora')),
          DataColumn(label: Text('Cliente')),
          DataColumn(label: Text('Telefono')),
          DataColumn(label: Text('Servizio')),
          DataColumn(label: Text('Barbiere')),
          DataColumn(label: Text('Azioni')),
        ],
        rows: [
          for (final p in _prenotazioni)
            DataRow(
              cells: [
                DataCell(Text(_hhmm(p.dataOra))),
                DataCell(Text(p.cliente.nomeCompleto)),
                DataCell(Text(p.cliente.telefono)),
                DataCell(Text(p.servizio.nome)),
                DataCell(Text(p.barbiere)),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Sposta',
                        icon: const Icon(Icons.edit_calendar_outlined),
                        onPressed: () => _sposta(p),
                      ),
                      IconButton(
                        tooltip: 'Annulla',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _annulla(p),
                      ),
                    ],
                  ),
                ),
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
          title: const Text('AREA BARBIERE'),
          actions: [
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
          maxWidth: 1000,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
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
                const SizedBox(height: 8),
                _filtri(),
                const SizedBox(height: 16),
                Text(
                  '${_prenotazioni.length} appuntamenti',
                  style: const TextStyle(color: AppColors.testoSecondario),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  decoration: AppTheme.card(),
                  child: _tabella(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
