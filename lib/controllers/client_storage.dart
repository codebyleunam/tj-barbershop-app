import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/client/client_model.dart';

/// Ricorda sul dispositivo i dati del cliente (nome, cognome, telefono) così,
/// quando torna, non deve riscriverli. Sul web usa lo spazio del browser.
/// I dati restano solo su questo dispositivo e si possono cancellare.
class ClientStorage {
  static const _chiaveCliente = 'cliente';
  static const _chiavePrivacy = 'cliente_privacy_il';

  /// Cliente salvato, oppure null se non c'è (o i dati sono illeggibili).
  static Future<ClientModel?> carica() async {
    final prefs = await SharedPreferences.getInstance();
    final testo = prefs.getString(_chiaveCliente);
    if (testo == null) return null;
    try {
      return ClientModel.fromMap(jsonDecode(testo) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Salva il cliente e, se ha confermato l'informativa, quando l'ha fatto.
  static Future<void> salva(
    ClientModel cliente, {
    required bool privacyAccettata,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chiaveCliente, jsonEncode(cliente.toMap()));
    if (privacyAccettata) {
      await prefs.setString(_chiavePrivacy, DateTime.now().toIso8601String());
    }
  }

  /// true se in passato ha già confermato di aver letto l'informativa.
  static Future<bool> privacyAccettata() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_chiavePrivacy);
  }

  /// Cancella tutto ciò che è stato ricordato su questo dispositivo.
  static Future<void> dimentica() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_chiaveCliente);
    await prefs.remove(_chiavePrivacy);
  }
}
