class BarberModel {
  final String nome;
  final String foto; // percorso dell'immagine negli asset

  const BarberModel({required this.nome, required this.foto});
}

class BarberService {
  // Lista statica con tutti i barbieri
  static const List<BarberModel> barbieri = [
    BarberModel(nome: 'Johnne', foto: 'lib/assets/johnne.png'),
    BarberModel(nome: 'Jacopo', foto: 'lib/assets/jacopo.png'),
  ];
}
