import '../models/barber/orari_negozio.dart';
import '../models/booking/orario_slot.dart';

/// Genera gli slot di UN giorno, seguendo le regole di OrariNegozio
/// (09:00-18:30, ogni 30 minuti, senza pausa pranzo e senza domenica).
class CalendarManager {
  // Data attualmente selezionata
  DateTime _dataCorrente;

  // Lista degli slot generati
  List<OrarioSlot> _slotDisponibili = [];

  // Orari già prenotati (restano in memoria finché l'app è aperta)
  final Set<DateTime> _slotPrenotati = {};

  CalendarManager(this._dataCorrente) {
    generaSlot();
  }

  // Getter
  DateTime get dataCorrente => _dataCorrente;

  // Restituisce una lista non modificabile per proteggere i dati
  List<OrarioSlot> get slotList => List.unmodifiable(_slotDisponibili);

  void generaSlot() {
    _slotDisponibili = [
      for (final dataOra in OrariNegozio.orariSlot(_dataCorrente))
        OrarioSlot(
          dataOra: dataOra,
          disponibile: !_slotPrenotati.contains(dataOra),
        ),
    ];
  }

  /// Cambia giorno e rigenera gli slot.
  void cambiaData(DateTime nuovaData) {
    _dataCorrente = nuovaData;
    generaSlot();
  }

  /// Prenota uno slot. Restituisce false se non esiste o è già occupato.
  bool prenotaSlot(DateTime dataOra) {
    final index = _slotDisponibili.indexWhere((s) => s.dataOra == dataOra);
    if (index == -1 || !_slotDisponibili[index].disponibile) return false;

    _slotPrenotati.add(dataOra);
    _slotDisponibili[index].disponibile = false;
    return true;
  }
}
