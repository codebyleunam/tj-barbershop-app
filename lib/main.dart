import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

// 1. IMPORTA IL FILE DEL REPOSITORY DI FIRESTORE
import 'controllers/firestore_booking_repository.dart';
import 'controllers/booking_repository.dart';

import 'theme/app_theme.dart';
import 'views/onboarding_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 2. FORZA L'USO DI FIRESTORE COME ISTANZA GLOBALE
  BookingRepository.instance = FirestoreBookingRepository();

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
