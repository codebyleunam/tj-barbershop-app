import '../client/client_model.dart';
import 'orario_slot.dart';
import 'servizio_service.dart';

/// Una prenotazione: chi prenota, per quale servizio, con quale barbiere e quando.
class BookingModel {
  final ClientModel cliente;
  final ServizioItem servizio;
  final String barbiere; // es. "Johnny" o "Jacopo"
  final DateTime dataOra;

  const BookingModel({
    required this.cliente,
    required this.servizio,
    required this.barbiere,
    required this.dataOra,
  });

  /// ID unico della prenotazione = ID dello slot (data, ora, barbiere).
  String get slotId => OrarioSlot.creaId(dataOra, barbiere);
}
