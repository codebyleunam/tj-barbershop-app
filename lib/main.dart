import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart'; // 1. Importa Firebase Core
import 'firebase_options.dart'; // 2. Importa le opzioni appena generate

import 'theme/app_theme.dart';
import 'views/onboarding_view.dart';

void main() async {
  // 3. Rendi il main asincrono
  WidgetsFlutterBinding
      .ensureInitialized(); // 4. Inizializza i binding di Flutter

  // 5. Inizializza Firebase con la configurazione della piattaforma
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const BarberApp());
}

class BarberApp extends StatelessWidget {
  const BarberApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TJ Barbershop',
      debugShowCheckedModeBanner: false,
      locale: const Locale('it'),
      supportedLocales: const [Locale('it'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.light,
      home: const OnboardingView(),
    );
  }
}
