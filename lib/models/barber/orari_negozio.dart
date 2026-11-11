/// Regole di apertura del negozio: lunedì-sabato, 09:00-18:00, pausa 13:00-14:00.
class OrariNegozio {
  static const int ricezioneInizio = 9; // prima ora
  static const int chiusura = 18; // l'ultimo slot parte alle 17:30
  static const int pausaInizio = 13;
  static const int pausaFine = 14;

  /// Il negozio è chiuso la domenica.
  static bool isAperto(DateTime giorno) => giorno.weekday != DateTime.sunday;

  /// true se l'ora cade nella pausa pranzo (13:00-13:59).
  static bool isInPausa(int ora) => ora >= pausaInizio && ora < pausaFine;
}
