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

  /// Converte l'oggetto in Map per il salvataggio o Firebase
  Map<String, dynamic> toMap() => {
        'nome': nome,
        'cognome': cognome,
        'telefono': telefono,
      };

  /// Ricostruisce il client model da una Map
  factory ClientModel.fromMap(Map<String, dynamic> map) => ClientModel(
        nome: map['nome'] as String? ?? '',
        cognome: map['cognome'] as String? ?? '',
        telefono: map['telefono'] as String? ?? '',
      );
}
