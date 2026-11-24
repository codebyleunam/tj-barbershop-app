import '../client/client_model.dart';
import 'orario_slot.dart';
import 'servizio_service.dart';

/// Una prenotazione: chi prenota, per quale servizio, con quale barbiere e quando.
class BookingModel {
  final ClientModel cliente;
  final ServizioItem servizio;
  final String barbiere; // es. "Jhonne" o "Jacopo"
  final DateTime dataOra; // orario di inizio

  const BookingModel({
    required this.cliente,
    required this.servizio,
    required this.barbiere,
    required this.dataOra,
  });

  /// ID della prenotazione = ID del suo primo slot.
  String get slotId => OrarioSlot.creaId(dataOra, barbiere);

  /// ID di tutti gli slot che la prenotazione occupa (1, 2, ... in base alla durata).
  List<String> get slotIds =>
      OrarioSlot.creaIds(dataOra, barbiere, servizio.slotNecessari);

  /// Orario di fine dell'appuntamento.
  DateTime get dataFine =>
      dataOra.add(Duration(minutes: servizio.durataMinuti));
}
