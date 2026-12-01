import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/barber/orari_negozio.dart';
import '../models/booking/booking_model.dart';
import '../models/booking/servizio_service.dart';
import '../models/client/client_model.dart';
import 'booking_repository.dart';

/// Versione del registro che salva su Firestore.
/// Due raccolte:
///  - slot_occupati/{slotId}: UN documento per OGNI slot da 30 minuti bloccato
///    (solo giorno, ora e barbiere: leggibile da tutti, senza dati personali)
///  - prenotazioni/{slotId}: UN documento per prenotazione, con ID del primo slot
///    e tutti i dati del cliente, durata compresa (leggibile solo dall'amministratore)
/// Un servizio da 60 minuti blocca 2 documenti in slot_occupati: la transazione
/// li scrive tutti o nessuno, così non possono nascere sovrapposizioni.
class FirestoreBookingRepository implements BookingRepository {
  final FirebaseFirestore _db;

  FirestoreBookingRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference get _slot => _db.collection('slot_occupati');
  CollectionReference get _pren => _db.collection('prenotazioni');

  String _chiaveGiorno(DateTime d) {
    String d2(int n) => n.toString().padLeft(2, '0');
    return '${d.year}${d2(d.month)}${d2(d.day)}';
  }

  DateTime _inizioSlot(DateTime inizio, int indice) =>
      inizio.add(Duration(minutes: OrariNegozio.minutiPerSlot * indice));

  Map<String, dynamic> _slotMap(DateTime dataOra, String barbiere) => {
        'barbiere': barbiere,
        'giorno': _chiaveGiorno(dataOra),
        'dataOra': Timestamp.fromDate(dataOra),
      };

  Map<String, dynamic> _prenMap(BookingModel p) => {
        'nome': p.cliente.nome,
        'cognome': p.cliente.cognome,
        'telefono': p.cliente.telefono,
        'servizio': p.servizio.nome,
        'prezzo': p.servizio.prezzo,
        'durata': p.servizio.durataMinuti,
        'barbiere': p.barbiere,
        'metodoPagamento': p.metodoPagamento.name,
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
          durataMinuti:
              (m['durata'] as num?)?.toInt() ?? OrariNegozio.minutiPerSlot,
        ),
        barbiere: m['barbiere'] as String,
        dataOra: (m['dataOra'] as Timestamp).toDate(),
        metodoPagamento:
            MetodoPagamento.daStringa(m['metodoPagamento'] as String?),
      );

  Map<String, dynamic> _mappaDocumento(Object? raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) {
      return raw.map((key, value) => MapEntry(key.toString(), value));
    }
    return <String, dynamic>{};
  }

  /// CREATE: transazione. Se anche uno solo degli slot è occupato non scrive nulla.
  @override
  Future<bool> crea(BookingModel p) {
    if (!OrariNegozio.rientraInOrario(p.dataOra, p.servizio.durataMinuti)) {
      return Future.value(false);
    }
    final ids = p.slotIds;

    return _db.runTransaction<bool>((tx) async {
      for (final id in ids) {
        if ((await tx.get(_slot.doc(id))).exists) return false;
      }
      for (int i = 0; i < ids.length; i++) {
        tx.set(
          _slot.doc(ids[i]),
          _slotMap(_inizioSlot(p.dataOra, i), p.barbiere),
        );
      }
      tx.set(_pren.doc(p.slotId), _prenMap(p));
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

  /// READ: prenotazioni di un giorno (solo per l'amministratore collegato).
  @override
  Future<List<BookingModel>> prenotazioniDelGiorno(
    DateTime giorno, {
    String? barbiere,
  }) async {
    Query q = _pren.where('giorno', isEqualTo: _chiaveGiorno(giorno));
    if (barbiere != null) q = q.where('barbiere', isEqualTo: barbiere);

    final snap = await q.get();
    final lista =
        snap.docs.map((d) => _daMappa(_mappaDocumento(d.data()))).toList();
    lista.sort((a, b) => a.dataOra.compareTo(b.dataOra));
    return lista;
  }

  /// READ: storico prenotazioni di un cliente filtrato per numero di telefono.
  Future<List<BookingModel>> prenotazioniCliente(String telefono) async {
    final pulito = telefono.trim();
    if (pulito.isEmpty) return [];

    final snap =
        await _pren.where('telefono', isEqualTo: pulito).limit(30).get();

    final lista =
        snap.docs.map((d) => _daMappa(_mappaDocumento(d.data()))).toList();
    lista.sort((a, b) => b.dataOra.compareTo(a.dataOra));
    return lista;
  }

  /// STREAM: osserva in tempo reale le prenotazioni del cliente per il badge.
  Stream<List<BookingModel>> osservaPrenotazioniCliente(String telefono) {
    final pulito = telefono.trim();
    if (pulito.isEmpty) return Stream.value([]);

    return _pren
        .where('telefono', isEqualTo: pulito)
        .limit(30)
        .snapshots()
        .map((snap) {
      final lista =
          snap.docs.map((d) => _daMappa(_mappaDocumento(d.data()))).toList();
      lista.sort((a, b) => b.dataOra.compareTo(a.dataOra));
      return lista;
    });
  }

  /// UPDATE: sposta a un altro orario di inizio. Libera i vecchi slot e blocca i nuovi.
  @override
  Future<bool> sposta(String slotId, DateTime nuovaDataOra) {
    return _db.runTransaction<bool>((tx) async {
      final vecchiaRef = _pren.doc(slotId);
      final vecchiaSnap = await tx.get(vecchiaRef);
      if (!vecchiaSnap.exists) return false;

      final vecchia = _daMappa(_mappaDocumento(vecchiaSnap.data()));
      final nuova = BookingModel(
        cliente: vecchia.cliente,
        servizio: vecchia.servizio,
        barbiere: vecchia.barbiere,
        dataOra: nuovaDataOra,
        metodoPagamento: vecchia.metodoPagamento,
      );
      if (!OrariNegozio.rientraInOrario(
        nuovaDataOra,
        nuova.servizio.durataMinuti,
      )) {
        return false;
      }

      final vecchiIds = vecchia.slotIds;
      final nuoviIds = nuova.slotIds;

      for (final id in nuoviIds) {
        if (vecchiIds.contains(id)) continue;
        if ((await tx.get(_slot.doc(id))).exists) return false;
      }

      for (final id in vecchiIds) {
        if (!nuoviIds.contains(id)) tx.delete(_slot.doc(id));
      }
      for (int i = 0; i < nuoviIds.length; i++) {
        tx.set(
          _slot.doc(nuoviIds[i]),
          _slotMap(_inizioSlot(nuovaDataOra, i), nuova.barbiere),
        );
      }
      tx.delete(vecchiaRef);
      tx.set(_pren.doc(nuova.slotId), _prenMap(nuova));
      return true;
    });
  }

  /// UPDATE: sposta la prenotazione a un altro barbiere mantenendo data e ora.
  @override
  Future<bool> spostaBarbiere(String slotId, String nuovoBarbiere) async {
    final snap = await _pren.doc(slotId).get();
    if (!snap.exists) return false;

    final vecchia = _daMappa(_mappaDocumento(snap.data()));
    if (vecchia.barbiere == nuovoBarbiere) return true;

    final nuova = BookingModel(
      cliente: vecchia.cliente,
      servizio: vecchia.servizio,
      barbiere: nuovoBarbiere,
      dataOra: vecchia.dataOra,
      metodoPagamento: vecchia.metodoPagamento,
    );

    final creata = await crea(nuova);
    if (!creata) return false;

    await annulla(slotId);
    return true;
  }

  /// UPDATE: aggiorna il metodo di pagamento (e opzionalmente lo stato di blocco).
  Future<void> aggiornaPagamento(
    String slotId,
    MetodoPagamento metodo, {
    bool? bloccato,
  }) async {
    final dati = <String, dynamic>{
      'metodoPagamento': metodo.name,
      if (bloccato != null) 'pagamentoBloccato': bloccato,
    };
    await _pren.doc(slotId).update(dati);
  }

  /// DELETE: annulla la prenotazione e libera tutti i suoi slot.
  @override
  Future<void> annulla(String slotId) async {
    final snap = await _pren.doc(slotId).get();
    final ids =
        snap.exists ? _daMappa(_mappaDocumento(snap.data())).slotIds : [slotId];

    final batch = _db.batch();
    for (final id in ids) {
      batch.delete(_slot.doc(id));
    }
    batch.delete(_pren.doc(slotId));
    await batch.commit();
  }

  /// DELETE (lato cliente): elimina prenotazione e slot senza eseguire una .get(),
  /// rispettando le Firestore Rules che limitano `allow get` al solo admin.
  Future<bool> annullaDaCliente(BookingModel p) async {
    try {
      final batch = _db.batch();
      for (final id in p.slotIds) {
        batch.delete(_slot.doc(id));
      }
      batch.delete(_pren.doc(p.slotId));
      await batch.commit();
      return true;
    } catch (_) {
      return false;
    }
  }
}
