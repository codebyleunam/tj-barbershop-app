import 'package:flutter/material.dart';

import '../controllers/firestore_booking_repository.dart';
import '../models/booking/booking_model.dart';
import '../models/booking/servizio_service.dart';
import '../models/client/client_model.dart';
import '../theme/app_theme.dart';
import 'calendario_view.dart';
import 'widgets/app_background.dart';
import 'widgets/primary_button.dart';
import 'widgets/responsive_body.dart';
import 'widgets/step_label.dart';

/// PASSO 2: scelta del servizio, con l'icona di ciascun servizio.
class ServizioView extends StatefulWidget {
  final ClientModel client;

  const ServizioView({super.key, required this.client});

  @override
  State<ServizioView> createState() => _ServizioViewState();
}

class _ServizioViewState extends State<ServizioView> {
  final FirestoreBookingRepository _repository = FirestoreBookingRepository();
  ServizioItem? _selezionato;

  // Quale immagine usare per ogni servizio (in base al nome)
  String? _assetPer(String nome) {
    final n = nome.toLowerCase();
    if (n.contains('pulizia') || n.contains('collo')) return 'lotion.png';
    if (n.contains('taglio')) return 'scissors.png';
    if (n.contains('rasatura') || n.contains('boccia') || n.contains('barba')) {
      if (n.contains('bambino')) return 'scissors.png';
      return 'razor.png';
    }
    if (n.contains('colore') || n.contains('tinta')) return 'hair-color.png';
    return null;
  }

  Widget _icona(String nome) {
    final asset = _assetPer(nome);

    return Container(
      width: 58,
      height: 58,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.crema,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.linea),
      ),
      child: asset == null
          ? const Icon(Icons.content_cut, color: AppColors.inchiostro)
          : Image.asset(
              'lib/assets/$asset',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.content_cut, color: AppColors.inchiostro),
            ),
    );
  }

  Widget _campanellaStorico() {
    final telefono = widget.client.telefono.trim();

    return StreamBuilder<List<BookingModel>>(
      stream: _repository.osservaPrenotazioniCliente(telefono),
      builder: (context, snapshot) {
        final visite = snapshot.data ?? const <BookingModel>[];
        final haPrenotazioni = visite.isNotEmpty;

        return IconButton(
          tooltip: 'Riepilogo e storico visite',
          icon: Badge(
            isLabelVisible: haPrenotazioni,
            label: Text('${visite.length}'),
            child: const Icon(
              Icons.notifications_outlined,
              color: AppColors.inchiostro,
            ),
          ),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => StoricoVisiteView(
                  client: widget.client,
                  telefono: telefono,
                  repository: _repository,
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final servizi = ServizioService.serviziDisponibili;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('SERVIZIO'),
          actions: [
            _campanellaStorico(),
          ],
        ),
        body: ResponsiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              const StepLabel(corrente: 2, totale: 3),
              const SizedBox(height: 6),
              Text(
                'Ciao ${widget.client.nome}, cosa facciamo oggi?',
                style: const TextStyle(
                  color: AppColors.inchiostro,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              for (final servizio in servizi)
                GestureDetector(
                  onTap: () => setState(() => _selezionato = servizio),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration:
                        AppTheme.card(selected: _selezionato == servizio),
                    child: Row(
                      children: [
                        _icona(servizio.nome),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                servizio.nome,
                                style: const TextStyle(
                                  color: AppColors.inchiostro,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${servizio.durataMinuti} min',
                                style: const TextStyle(
                                  color: AppColors.testoSecondario,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '€ ${servizio.prezzo.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: AppColors.oliva,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        bottomNavigationBar: PrimaryButton(
          label: 'Continua',
          onPressed: _selezionato == null
              ? null
              : () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CalendarioView(
                        client: widget.client,
                        servizio: _selezionato!,
                      ),
                    ),
                  ),
        ),
      ),
    );
  }
}

/// Schermata di riepilogo della prenotazione e delle visite precedenti.
class StoricoVisiteView extends StatefulWidget {
  final ClientModel client;
  final String telefono;
  final FirestoreBookingRepository repository;

  const StoricoVisiteView({
    super.key,
    required this.client,
    required this.telefono,
    required this.repository,
  });

  @override
  State<StoricoVisiteView> createState() => _StoricoVisiteViewState();
}

class _StoricoVisiteViewState extends State<StoricoVisiteView> {
  String? _inAnnullamentoSlotId;

  String _formatDataOra(DateTime dt) {
    String d2(int n) => n.toString().padLeft(2, '0');
    return '${d2(dt.day)}/${d2(dt.month)}/${dt.year} • ${d2(dt.hour)}:${d2(dt.minute)}';
  }

  ServizioItem _risolviServizio(BookingModel b) {
    for (final s in ServizioService.serviziDisponibili) {
      if (s.nome.toLowerCase() == b.servizio.nome.toLowerCase()) {
        return s;
      }
    }
    return b.servizio;
  }

  void _riprenota(BuildContext context, BookingModel b) {
    final servizioDaRiprenotare = _risolviServizio(b);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CalendarioView(
          client: widget.client,
          servizio: servizioDaRiprenotare,
        ),
      ),
    );
  }

  Future<void> _annullaPrenotazione(BookingModel b) async {
    final conferma = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cremaChiaro,
        title: const Text('Annullare l’appuntamento?'),
        content: Text(
          'Vuoi annullare ${b.servizio.nome} con ${b.barbiere} del ${_formatDataOra(b.dataOra)}? Lo slot tornerà subito disponibile.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Indietro'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Annulla'),
          ),
        ],
      ),
    );

    if (conferma != true || !mounted) return;

    setState(() => _inAnnullamentoSlotId = b.slotId);
    final ok = await widget.repository.annullaDaCliente(b);
    if (!mounted) return;
    setState(() => _inAnnullamentoSlotId = null);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Appuntamento annullato e slot liberato.'
              : 'Impossibile annullare l’appuntamento. Riprova.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pulito = widget.telefono.trim();

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Le tue visite')),
        body: ResponsiveBody(
          child: pulito.isEmpty
              ? const Center(
                  child: Text(
                    'Nessun numero di telefono associato.',
                    style: TextStyle(color: AppColors.inchiostro),
                  ),
                )
              : StreamBuilder<List<BookingModel>>(
                  stream: widget.repository.osservaPrenotazioniCliente(pulito),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return const Center(
                        child: Text(
                          'Impossibile caricare lo storico visite.',
                          style: TextStyle(color: AppColors.inchiostro),
                        ),
                      );
                    }

                    final visite = List<BookingModel>.from(
                      snapshot.data ?? const <BookingModel>[],
                    )..sort((a, b) => b.dataOra.compareTo(a.dataOra));

                    if (visite.isEmpty) {
                      return const Center(
                        child: Text(
                          'Nessuna visita trovata per questo numero.',
                          style: TextStyle(color: AppColors.inchiostro),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                      itemCount: visite.length,
                      itemBuilder: (context, index) {
                        final b = visite[index];
                        final isUltima = index == 0;
                        final isFutura = b.dataOra.isAfter(DateTime.now());
                        final puoAnnullare = isUltima && isFutura;
                        final inCorso = _inAnnullamentoSlotId == b.slotId;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: AppTheme.card(selected: isUltima),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    puoAnnullare
                                        ? Icons.event_available
                                        : Icons.history,
                                    color: AppColors.inchiostro,
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${b.servizio.nome} • ${b.barbiere}',
                                          style: const TextStyle(
                                            color: AppColors.inchiostro,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _formatDataOra(b.dataOra),
                                          style: const TextStyle(
                                            color: AppColors.testoSecondario,
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          'Pagamento: ${b.metodoPagamento.name} • € ${b.servizio.prezzo.toStringAsFixed(2)}',
                                          style: const TextStyle(
                                            color: AppColors.oliva,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isUltima)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.crema,
                                        borderRadius: BorderRadius.circular(12),
                                        border:
                                            Border.all(color: AppColors.linea),
                                      ),
                                      child: Text(
                                        isFutura ? 'Prossima' : 'Ultima',
                                        style: const TextStyle(
                                          color: AppColors.inchiostro,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                alignment: WrapAlignment.end,
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (puoAnnullare)
                                    TextButton.icon(
                                      onPressed: inCorso
                                          ? null
                                          : () => _annullaPrenotazione(b),
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 18,
                                        color: Colors.redAccent,
                                      ),
                                      label: Text(
                                        inCorso ? 'Annullamento...' : 'Annulla',
                                        style: const TextStyle(
                                          color: Colors.redAccent,
                                        ),
                                      ),
                                    ),
                                  OutlinedButton.icon(
                                    onPressed: inCorso
                                        ? null
                                        : () => _riprenota(context, b),
                                    icon: const Icon(Icons.replay, size: 18),
                                    label: const Text('Riprenota'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.inchiostro,
                                      side: const BorderSide(
                                        color: AppColors.linea,
                                      ),
                                      backgroundColor: AppColors.crema,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ),
    );
  }
}
