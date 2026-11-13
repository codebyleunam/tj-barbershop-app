import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../controllers/auth_service.dart';
import 'admin_login_view.dart';
import 'admin_view.dart';
import 'client_view.dart';

/// PASSO 0: benvenuto.
/// Su telefono: immagine sopra e testo sotto.
/// Su schermi larghi (web, tablet): immagine a sinistra e testo a destra.
/// Sfondo crema uniforme: barber.png ha già le sue strisce disegnate.
class OnboardingView extends StatelessWidget {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDEEE8),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final largo = box.maxWidth >= 800;

            final immagine = Image.asset(
              'lib/assets/barber.jpeg',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Center(
                child: Icon(
                  Icons.content_cut,
                  size: 80,
                  color: AppColors.inchiostro,
                ),
              ),
            );

            final testo = Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Benvenuto!',
                      style: TextStyle(
                        color: AppColors.inchiostro,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Prenota il tuo appuntamento in pochi tocchi: scegli il servizio e l\'orario che preferisci.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.testoSecondario,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: AppColors.inchiostro,
                          foregroundColor: AppColors.crema,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ClientView(),
                            ),
                          );
                        },
                        child: const Text(
                          'Inizia',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Ingresso provvisorio all'area del barbiere (da proteggere con login)
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AuthService.loggato
                                ? const AdminView()
                                : const AdminLoginView(),
                          ),
                        );
                      },
                      child: const Text(
                        'Area barbiere',
                        style: TextStyle(color: AppColors.testoSecondario),
                      ),
                    ),
                  ],
                ),
              ),
            );

            if (largo) {
              return Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: immagine,
                    ),
                  ),
                  Expanded(flex: 4, child: Center(child: testo)),
                ],
              );
            }

            return Column(
              children: [
                Expanded(child: immagine),
                testo,
              ],
            );
          },
        ),
      ),
    );
  }
}
