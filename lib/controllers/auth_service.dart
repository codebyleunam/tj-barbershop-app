import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

/// Accesso del barbiere amministratore (email e password gestite da Firebase).
/// Le credenziali NON stanno nel codice: l'utente si crea nella console Firebase
/// e la password la digita Jhonne nella schermata di accesso.
class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static bool get loggato => _auth.currentUser != null;
  static String? get email => _auth.currentUser?.email;

  /// Restituisce null se l'accesso riesce, altrimenti il messaggio da mostrare.
  /// [restaCollegato]: se true la sessione resta anche dopo aver chiuso il browser,
  /// se false finisce alla chiusura della scheda (solo sul web).
  static Future<String?> accedi(
    String email,
    String password, {
    bool restaCollegato = true,
  }) async {
    try {
      if (kIsWeb) {
        await _auth.setPersistence(
          restaCollegato ? Persistence.LOCAL : Persistence.SESSION,
        );
      }
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'invalid-credential':
        case 'wrong-password':
        case 'user-not-found':
        case 'invalid-email':
          return 'Email o password errate';
        case 'too-many-requests':
          return 'Troppi tentativi, riprova tra qualche minuto';
        case 'network-request-failed':
          return 'Connessione assente';
        default:
          return 'Accesso non riuscito (${e.code})';
      }
    }
  }

  static Future<void> esci() => _auth.signOut();
}
