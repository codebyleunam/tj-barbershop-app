import '../models/barber/orari_negozio.dart';
import '../models/booking/booking_model.dart';
import 'firestore_booking_repository.dart';

/// Il "gestore del registro": l'unico punto che sa dove stanno le prenotazioni.
/// Le schermate chiamano questi metodi e non sanno se sotto c'è la memoria
/// del telefono o un database online.
///
/// Un servizio lungo occupa più slot consecutivi (es. 60 min = 2 slot):
/// il registro li blocca tutti insieme.
///
/// C = crea | R = idOccupati, prenotazioniDelGiorno | U = sposta, spostaBarbiere | D = annulla
abstract class BookingRepository {
  /// Versione usata dall'app. Si sceglie in main.dart.
  static BookingRepository instance = FirestoreBookingRepository();

  /// CREATE: salva la prenotazione e blocca tutti i suoi slot.
  /// false se anche uno solo è già occupato o se esce dall'orario del negozio.
  Future<bool> crea(BookingModel prenotazione);

  /// READ: ID di TUTTI gli slot occupati di un barbiere in un giorno.
  Future<Set<String>> idOccupati(DateTime giorno, String barbiere);

  /// READ: elenco completo delle prenotazioni di un giorno (per l'amministratore).
  Future<List<BookingModel>> prenotazioniDelGiorno(
    DateTime giorno, {
    String? barbiere,
  });

  /// UPDATE: sposta una prenotazione a un altro orario di inizio.
  Future<bool> sposta(String slotId, DateTime nuovaDataOra);

  /// UPDATE: sposta una prenotazione a un altro barbiere (stessa data e ora).
  Future<bool> spostaBarbiere(String slotId, String nuovoBarbiere);

  /// DELETE: annulla una prenotazione e libera tutti i suoi slot.
  Future<void> annulla(String slotId);
}

/// Versione in memoria: i dati esistono finché l'app è aperta.
class MemoryBookingRepository implements BookingRepository {
  // chiave = ID del primo slot (come una chiave primaria)
  final Map<String, BookingModel> _prenotazioni = {};
  // ID di tutti gli slot bloccati
  final Set<String> _occupati = {};

  bool _stessoGiorno(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _prefissoGiorno(DateTime d) {
    String d2(int n) => n.toString().padLeft(2, '0');
    return '${d.year}${d2(d.month)}${d2(d.day)}';
  }

  @override
  Future<bool> crea(BookingModel p) async {
    if (!OrariNegozio.rientraInOrario(p.dataOra, p.servizio.durataMinuti)) {
      return false;
    }
    final ids = p.slotIds;
    if (ids.any(_occupati.contains)) return false;

    _prenotazioni[p.slotId] = p;
    _occupati.addAll(ids);
    return true;
  }

  @override
  Future<Set<String>> idOccupati(DateTime giorno, String barbiere) async {
    final prefisso = _prefissoGiorno(giorno);
    final suffisso = '_${barbiere.toLowerCase()}';
    return _occupati
        .where((id) => id.startsWith(prefisso) && id.endsWith(suffisso))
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
    if (!OrariNegozio.rientraInOrario(
      nuovaDataOra,
      nuova.servizio.durataMinuti,
    )) {
      return false;
    }

    // Gli slot della stessa prenotazione non contano come occupati
    final propri = vecchia.slotIds.toSet();
    final nuoviIds = nuova.slotIds;
    if (nuoviIds.any((id) => _occupati.contains(id) && !propri.contains(id))) {
      return false;
    }

    _occupati.removeAll(propri);
    _prenotazioni.remove(slotId);
    _occupati.addAll(nuoviIds);
    _prenotazioni[nuova.slotId] = nuova;
    return true;
  }

  @override
  Future<bool> spostaBarbiere(String slotId, String nuovoBarbiere) async {
    final vecchia = _prenotazioni[slotId];
    if (vecchia == null) return false;
    if (vecchia.barbiere == nuovoBarbiere) return true;

    final nuova = BookingModel(
      cliente: vecchia.cliente,
      servizio: vecchia.servizio,
      barbiere: nuovoBarbiere,
      dataOra: vecchia.dataOra,
    );

    if (nuova.slotIds.any(_occupati.contains)) return false;

    _occupati.removeAll(vecchia.slotIds);
    _prenotazioni.remove(slotId);
    _occupati.addAll(nuova.slotIds);
    _prenotazioni[nuova.slotId] = nuova;
    return true;
  }

  @override
  Future<void> annulla(String slotId) async {
    final p = _prenotazioni.remove(slotId);
    if (p != null) _occupati.removeAll(p.slotIds);
  }
}
