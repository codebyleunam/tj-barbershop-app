import '../models/barber/orari_negozio.dart'; // se la classe sta in barber_model.dart, importa quel file
import '../models/booking/orario_slot.dart';

/// Gestisce gli slot orari di UN giorno (dalle 09:00 alle 18:00, ogni 30 minuti,
/// escluso il pranzo 13:00-14:00 e la domenica).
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
    _slotDisponibili = [];

    // Domenica: nessuno slot
    if (!OrariNegozio.isAperto(_dataCorrente)) return;

    for (int ora = OrariNegozio.ricezioneInizio;
        ora < OrariNegozio.chiusura;
        ora++) {
      // Pausa pranzo: salta 13:00 e 13:30
      if (OrariNegozio.isInPausa(ora)) continue;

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
