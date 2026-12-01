import '../barber/orari_negozio.dart';

class ServizioItem {
  final String nome;
  final double prezzo;
  final int durataMinuti;

  const ServizioItem({
    required this.nome,
    required this.prezzo,
    required this.durataMinuti,
  });

  /// Quanti slot da 30 minuti occupa in agenda (arrotondato per eccesso).
  int get slotNecessari => (durataMinuti / OrariNegozio.minutiPerSlot).ceil();
}

class ServizioService {
  // Lista statica con tutti i servizi, i prezzi in euro e le durate in minuti
  static const List<ServizioItem> serviziDisponibili = [
    ServizioItem(nome: "Taglio e Barba", prezzo: 26.0, durataMinuti: 60),
    ServizioItem(nome: "Taglio T.J.", prezzo: 18.0, durataMinuti: 30),
    ServizioItem(
        nome: "Taglio Forze Dell'Ordine", prezzo: 13.0, durataMinuti: 30),
    ServizioItem(nome: "Taglio Over 70", prezzo: 15.0, durataMinuti: 15),
    ServizioItem(nome: "Taglio Bambino", prezzo: 10.0, durataMinuti: 30),
    ServizioItem(nome: "Barba Tradizionale", prezzo: 13.0, durataMinuti: 30),
    ServizioItem(
        nome: "Rasatura Barba e Boccia", prezzo: 20.0, durataMinuti: 60),
    ServizioItem(nome: "Boccia", prezzo: 10.0, durataMinuti: 30),
    ServizioItem(
        nome: "Pulizia Collo e Basette", prezzo: 5.0, durataMinuti: 10),
  ];
}
