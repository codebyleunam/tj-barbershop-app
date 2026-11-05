class ServizioItem {
  final String nome;
  final double prezzo;

  const ServizioItem({required this.nome, required this.prezzo});
}

class ServizioService {
  // Lista statica con tutti i servizi e i relativi prezzi in euro
  static const List<ServizioItem> serviziDisponibili = [
    ServizioItem(nome: "Taglio e Barba", prezzo: 26.0),
    ServizioItem(nome: "Barba Tradizionale", prezzo: 13.0),
    ServizioItem(nome: "Rasatura Barba e Boccia", prezzo: 20.0),
    ServizioItem(nome: "Boccia", prezzo: 10.0),
    ServizioItem(nome: "Pulizia Collo", prezzo: 5.0),
  ];
}
