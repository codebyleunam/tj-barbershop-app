/// Regole di apertura del negozio:
/// lunedì dalle 14:00 alle 19:00;
/// martedì-sabato dalle 09:00 alle 19:00, pausa pranzo 13:00-14:00.
/// L'ultimo slot utile parte alle 18:30 e chiude alle 19:00.
class OrariNegozio {
  static const int minutiPerSlot = 30;
  static const int aperturaStandardMinuti = 9 * 60; // 09:00
  static const int aperturaLunediMinuti = 14 * 60; // 14:00
  static const int chiusuraMinuti =
      19 * 60; // 19:00 (Chiusura tassativa, ultimo slot: 18:30)
  static const int pausaInizioMinuti = 13 * 60; // 13:00
  static const int pausaFineMinuti = 14 * 60; // 14:00

  /// Il negozio è chiuso la domenica.
  static bool isAperto(DateTime giorno) => giorno.weekday != DateTime.sunday;

  /// Minuti di apertura in base al giorno (lunedì alle 14:00, altri giorni alle 09:00).
  static int aperturaMinutiPer(DateTime giorno) =>
      giorno.weekday == DateTime.monday
          ? aperturaLunediMinuti
          : aperturaStandardMinuti;

  static int _minuti(DateTime d) => d.hour * 60 + d.minute;

  /// true se un appuntamento che parte da [inizio] e dura [durataMinuti]
  /// finisce entro la chiusura e non invade la pausa pranzo.
  static bool rientraInOrario(DateTime inizio, int durataMinuti) {
    final start = _minuti(inizio);
    final fine = start + durataMinuti;
    final apertura = aperturaMinutiPer(inizio);
    if (start < apertura || fine > chiusuraMinuti) return false;
    final invadePausa = start < pausaFineMinuti && fine > pausaInizioMinuti;
    return !invadePausa;
  }

  /// Orari di inizio degli slot di un giorno (ogni 30 minuti). Vuoto se chiuso.
  static List<DateTime> orariSlot(DateTime giorno) {
    if (!isAperto(giorno)) return [];
    final apertura = aperturaMinutiPer(giorno);
    final slot = <DateTime>[];
    for (int m = apertura;
        m + minutiPerSlot <= chiusuraMinuti;
        m += minutiPerSlot) {
      final inizio =
          DateTime(giorno.year, giorno.month, giorno.day, m ~/ 60, m % 60);
      if (rientraInOrario(inizio, minutiPerSlot)) slot.add(inizio);
    }
    return slot;
  }
}
