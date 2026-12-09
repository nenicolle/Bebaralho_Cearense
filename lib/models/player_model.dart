class Jogador {
  static int _sequencia = 0;
  final String id;
  final String nome;
  final String avatar;

  Jogador({String? id, required this.nome, required this.avatar})
      : id = id ??
            'jogador_${DateTime.now().microsecondsSinceEpoch}_${_sequencia++}';

  Jogador copiarCom({String? nome, String? avatar}) =>
      Jogador(id: id, nome: nome ?? this.nome, avatar: avatar ?? this.avatar);

  Map<String, dynamic> toJson() => {
        'id': id,
        'nome': nome,
        'avatar': avatar,
      };

  factory Jogador.fromJson(Map<String, dynamic> json) {
    return Jogador(
      id: json['id'] as String?,
      nome: json['nome'],
      avatar: json['avatar'],
    );
  }
}
