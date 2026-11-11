import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/booking/booking_model.dart';
import '../models/booking/servizio_service.dart';
import '../models/client/client_model.dart';
import 'booking_repository.dart';

/// Versione del registro che salva su Firestore.
/// Due raccolte:
///  - slot_occupati/{slotId}: solo giorno, ora e barbiere (leggibile da tutti,
///    serve per colorare di grigio gli orari presi, senza dati personali)
///  - prenotazioni/{slotId}: tutti i dati del cliente (leggibile solo dai barbieri)
/// L'ID del documento è l'ID dello slot (es. 20261105_1030_johnny): due
/// prenotazioni sullo stesso orario e barbiere non possono coesistere.
class FirestoreBookingRepository implements BookingRepository {
  final FirebaseFirestore _db;

  FirestoreBookingRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _slot =>
      _db.collection('slot_occupati');
  CollectionReference<Map<String, dynamic>> get _pren =>
      _db.collection('prenotazioni');

  // Chiave del giorno, es. 20261105
  String _chiaveGiorno(DateTime d) {
    String d2(int n) => n.toString().padLeft(2, '0');
    return '${d.year}${d2(d.month)}${d2(d.day)}';
  }

  Map<String, dynamic> _slotMap(BookingModel p) => {
        'barbiere': p.barbiere,
        'giorno': _chiaveGiorno(p.dataOra),
        'dataOra': Timestamp.fromDate(p.dataOra),
      };

  Map<String, dynamic> _prenMap(BookingModel p) => {
        'nome': p.cliente.nome,
        'cognome': p.cliente.cognome,
        'telefono': p.cliente.telefono,
        'servizio': p.servizio.nome,
        'prezzo': p.servizio.prezzo,
        'barbiere': p.barbiere,
        'giorno': _chiaveGiorno(p.dataOra),
        'dataOra': Timestamp.fromDate(p.dataOra),
        'creataIl': FieldValue.serverTimestamp(),
      };

  BookingModel _daMappa(Map<String, dynamic> m) => BookingModel(
        cliente: ClientModel(
          nome: m['nome'] as String,
          cognome: m['cognome'] as String,
          telefono: m['telefono'] as String,
        ),
        servizio: ServizioItem(
          nome: m['servizio'] as String,
          prezzo: (m['prezzo'] as num).toDouble(),
        ),
        barbiere: m['barbiere'] as String,
        dataOra: (m['dataOra'] as Timestamp).toDate(),
      );

  /// CREATE: transazione. Se lo slot esiste già, non scrive nulla e restituisce false.
  @override
  Future<bool> crea(BookingModel prenotazione) {
    final id = prenotazione.slotId;
    return _db.runTransaction<bool>((tx) async {
      final slotRef = _slot.doc(id);
      final occupato = (await tx.get(slotRef)).exists;
      if (occupato) return false;

      tx.set(slotRef, _slotMap(prenotazione));
      tx.set(_pren.doc(id), _prenMap(prenotazione));
      return true;
    });
  }

  /// READ: ID degli slot occupati di un barbiere in un giorno.
  @override
  Future<Set<String>> idOccupati(DateTime giorno, String barbiere) async {
    final snap = await _slot
        .where('giorno', isEqualTo: _chiaveGiorno(giorno))
        .where('barbiere', isEqualTo: barbiere)
        .get();
    return snap.docs.map((d) => d.id).toSet();
  }

  /// READ: prenotazioni di un giorno (solo per i barbieri collegati).
  @override
  Future<List<BookingModel>> prenotazioniDelGiorno(
    DateTime giorno, {
    String? barbiere,
  }) async {
    Query<Map<String, dynamic>> q =
        _pren.where('giorno', isEqualTo: _chiaveGiorno(giorno));
    if (barbiere != null) q = q.where('barbiere', isEqualTo: barbiere);

    final snap = await q.get();
    final lista = snap.docs.map((d) => _daMappa(d.data())).toList();
    lista.sort((a, b) => a.dataOra.compareTo(b.dataOra));
    return lista;
  }

  /// UPDATE: sposta a un altro orario. Il nuovo ID contiene data e ora, quindi
  /// si crea il nuovo documento e si elimina il vecchio, tutto in una transazione.
  @override
  Future<bool> sposta(String slotId, DateTime nuovaDataOra) {
    return _db.runTransaction<bool>((tx) async {
      final vecchiaRef = _pren.doc(slotId);
      final vecchia = await tx.get(vecchiaRef);
      if (!vecchia.exists) return false;

      final p = _daMappa(vecchia.data()!);
      final nuova = BookingModel(
        cliente: p.cliente,
        servizio: p.servizio,
        barbiere: p.barbiere,
        dataOra: nuovaDataOra,
      );

      final nuovoSlotRef = _slot.doc(nuova.slotId);
      if ((await tx.get(nuovoSlotRef)).exists) return false;

      tx.delete(_slot.doc(slotId));
      tx.delete(vecchiaRef);
      tx.set(nuovoSlotRef, _slotMap(nuova));
      tx.set(_pren.doc(nuova.slotId), _prenMap(nuova));
      return true;
    });
  }

  /// DELETE: annulla la prenotazione e libera lo slot.
  @override
  Future<void> annulla(String slotId) async {
    final batch = _db.batch();
    batch.delete(_slot.doc(slotId));
    batch.delete(_pren.doc(slotId));
    await batch.commit();
  }
}
