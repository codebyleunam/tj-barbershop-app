import '../barber/orari_negozio.dart';

/// Una fascia oraria prenotabile.
class OrarioSlot {
  final DateTime dataOra;
  bool disponibile;

  OrarioSlot({required this.dataOra, this.disponibile = true});

  /// ID unico di uno slot: data, ora e barbiere (es. 20261105_1030_jhonne).
  static String creaId(DateTime dataOra, String barbiere) {
    String d2(int n) => n.toString().padLeft(2, '0');
    return '${dataOra.year}${d2(dataOra.month)}${d2(dataOra.day)}'
        '_${d2(dataOra.hour)}${d2(dataOra.minute)}'
        '_${barbiere.toLowerCase()}';
  }

  /// ID di [quanti] slot consecutivi a partire da [inizio].
  /// Un servizio di 60 minuti occupa 2 slot, quindi 2 ID.
  static List<String> creaIds(DateTime inizio, String barbiere, int quanti) => [
        for (int i = 0; i < quanti; i++)
          creaId(
            inizio.add(Duration(minutes: OrariNegozio.minutiPerSlot * i)),
            barbiere,
          ),
      ];
}
