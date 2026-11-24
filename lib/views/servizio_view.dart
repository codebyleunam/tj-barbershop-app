import 'package:flutter/material.dart';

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
  ServizioItem? _selezionato;

  // Quale immagine usare per ogni servizio (in base al nome)
  String? _assetPer(String nome) {
    final n = nome.toLowerCase();
    if (n.contains('pulizia') || n.contains('collo')) return 'lotion.png';
    if (n.contains('taglio')) return 'scissors.png';
    if (n.contains('rasatura') || n.contains('boccia') || n.contains('barba')) {
      if (n.contains("bambino")) return "scissors.png";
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

  @override
  Widget build(BuildContext context) {
    final servizi = ServizioService.serviziDisponibili;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('SERVIZIO')),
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
