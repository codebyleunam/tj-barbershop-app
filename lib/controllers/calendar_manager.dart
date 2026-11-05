import '../models/booking/orario_slot.dart';

/// Gestisce gli slot orari di UN giorno (dalle 09:00 alle 18:00, ogni 30 minuti).
class CalendarManager {
  // Data attualmente selezionata
  DateTime _dataCorrente;

  // Lista degli slot generati
  List<OrarioSlot> _slotDisponibili = [];

  // Orari già prenotati (memorizzati in modo persistente)
  final Set<DateTime> _slotPrenotati = {};

  CalendarManager(this._dataCorrente) {
    generaSlot();
  }

  // Getter
  DateTime get dataCorrente => _dataCorrente;

  // Restituisce una lista non modificabile per proteggere i dati
  List<OrarioSlot> get slotList => List.unmodifiable(_slotDisponibili);

  /// Genera gli slot dalle 09:00 alle 18:00: l'ultimo inizia alle 17:30.
  void generaSlot() {
    _slotDisponibili = [];
    for (int ora = 9; ora < 18; ora++) {
      for (final minuti in [0, 30]) {
        final dataOra = DateTime(
          _dataCorrente.year,
          _dataCorrente.month,
          _dataCorrente.day,
          ora,
          minuti,
        );
        _slotDisponibili.add(
          OrarioSlot(
            dataOra: dataOra,
            disponibile: !_slotPrenotati.contains(dataOra),
          ),
        );
      }
    }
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
