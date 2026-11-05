class ClientModel {
  final String nome;
  final String cognome;
  final String telefono;

  const ClientModel({
    required this.nome,
    required this.cognome,
    required this.telefono,
  });

  String get nomeCompleto => '$nome $cognome';
}
