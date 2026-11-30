import '../client/client_model.dart';
import 'orario_slot.dart';
import 'servizio_service.dart';

enum MetodoPagamento {
  contanti('Contanti'),
  carta('Carta');

  final String etichetta;
  const MetodoPagamento(this.etichetta);

  static MetodoPagamento daStringa(String? valore) {
    if (valore?.toLowerCase() == 'carta') {
      return MetodoPagamento.carta;
    }
    return MetodoPagamento.contanti;
  }
}

/// Una prenotazione: chi prenota, per quale servizio, con quale barbiere e quando.
class BookingModel {
  final ClientModel cliente;
  final ServizioItem servizio;
  final String barbiere; // es. "Jhonne" o "Jacopo"
  final DateTime dataOra; // orario di inizio
  final MetodoPagamento metodoPagamento;

  const BookingModel({
    required this.cliente,
    required this.servizio,
    required this.barbiere,
    required this.dataOra,
    this.metodoPagamento = MetodoPagamento.contanti,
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
