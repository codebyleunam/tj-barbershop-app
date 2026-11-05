class OrarioSlot {
  final DateTime dataOra;
  bool disponibile;

  OrarioSlot({required this.dataOra, this.disponibile = true});

  static String creaId(DateTime dataOra, String barbiere) {
    String d2(int n) => n.toString().padLeft(2, '0');
    return '${dataOra.year}${d2(dataOra.month)}${d2(dataOra.day)}_${d2(dataOra.hour)}${d2(dataOra.minute)}_${barbiere.toLowerCase()}';
  }
}
