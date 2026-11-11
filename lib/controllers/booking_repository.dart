import '../models/booking/booking_model.dart';
import '../models/booking/orario_slot.dart';

/// Il "gestore del registro": l'unico punto che sa dove stanno le prenotazioni.
/// Le schermate chiamano questi metodi e non sanno se sotto c'è la memoria
/// del telefono o un database online.
///
/// C = crea | R = idOccupati, prenotazioniDelGiorno | U = sposta | D = annulla
abstract class BookingRepository {
  /// Versione usata dall'app. Con Firebase basterà sostituirla in main.dart:
  /// BookingRepository.instance = FirestoreBookingRepository();
  static BookingRepository instance = MemoryBookingRepository();

  /// CREATE: salva una prenotazione. false se lo slot è già occupato.
  Future<bool> crea(BookingModel prenotazione);

  /// READ: ID degli slot occupati di un barbiere in un giorno (senza dati personali).
  Future<Set<String>> idOccupati(DateTime giorno, String barbiere);

  /// READ: elenco completo delle prenotazioni di un giorno (per il barbiere).
  Future<List<BookingModel>> prenotazioniDelGiorno(
    DateTime giorno, {
    String? barbiere,
  });

  /// UPDATE: sposta una prenotazione a un altro orario. false se è occupato.
  Future<bool> sposta(String slotId, DateTime nuovaDataOra);

  /// DELETE: annulla una prenotazione.
  Future<void> annulla(String slotId);
}

/// Versione in memoria: i dati esistono finché l'app è aperta.
class MemoryBookingRepository implements BookingRepository {
  // chiave = ID dello slot, valore = prenotazione (come una tabella con chiave primaria)
  final Map<String, BookingModel> _prenotazioni = {};

  bool _stessoGiorno(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Future<bool> crea(BookingModel prenotazione) async {
    if (_prenotazioni.containsKey(prenotazione.slotId)) return false;
    _prenotazioni[prenotazione.slotId] = prenotazione;
    return true;
  }

  @override
  Future<Set<String>> idOccupati(DateTime giorno, String barbiere) async {
    return _prenotazioni.values
        .where((p) => p.barbiere == barbiere && _stessoGiorno(p.dataOra, giorno))
        .map((p) => OrarioSlot.creaId(p.dataOra, p.barbiere))
        .toSet();
  }

  @override
  Future<List<BookingModel>> prenotazioniDelGiorno(
    DateTime giorno, {
    String? barbiere,
  }) async {
    final lista = _prenotazioni.values
        .where((p) =>
            _stessoGiorno(p.dataOra, giorno) &&
            (barbiere == null || p.barbiere == barbiere))
        .toList();
    lista.sort((a, b) => a.dataOra.compareTo(b.dataOra));
    return lista;
  }

  @override
  Future<bool> sposta(String slotId, DateTime nuovaDataOra) async {
    final vecchia = _prenotazioni[slotId];
    if (vecchia == null) return false;

    final nuova = BookingModel(
      cliente: vecchia.cliente,
      servizio: vecchia.servizio,
      barbiere: vecchia.barbiere,
      dataOra: nuovaDataOra,
    );
    if (_prenotazioni.containsKey(nuova.slotId)) return false;

    _prenotazioni.remove(slotId);
    _prenotazioni[nuova.slotId] = nuova;
    return true;
  }

  @override
  Future<void> annulla(String slotId) async {
    _prenotazioni.remove(slotId);
  }
}
