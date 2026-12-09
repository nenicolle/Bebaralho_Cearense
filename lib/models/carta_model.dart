enum TipoRegra {
  orientacao('orientacao'),
  escolherJogadores('escolher_jogadores'),
  resposta('resposta'),
  afastar('afastar'),
  inverterSentido('inverter_sentido'),
  comprarExtra('comprar_extra'),
  alterarCoins('alterar_coins'),
  trocarPosicoes('trocar_posicoes'),
  trocarCoins('trocar_coins'),
  transferirCoin('transferir_coin'),
  guardarCarta('guardar_carta'),
  efeitoTemporario('efeito_temporario'),
  escolherProximo('escolher_proximo'),
  cronometro('cronometro');

  final String codigo;
  const TipoRegra(this.codigo);
}

class OpcaoRegra {
  final String id;
  final String rotulo;
  final List<RegraCarta> regras;
  OpcaoRegra({required this.id, required this.rotulo, required this.regras});
}

class RegraCarta {
  final TipoRegra tipo;
  final Map<String, dynamic> parametros;
  final List<OpcaoRegra> opcoes;
  final List<RegraCarta> aoUsar;
  final List<RegraCarta> aoEscolher;
  RegraCarta._(
      this.tipo, this.parametros, this.opcoes, this.aoUsar, this.aoEscolher);

  factory RegraCarta.deJson(Map<String, dynamic> dados) {
    final tipos =
        TipoRegra.values.where((tipo) => tipo.codigo == dados['tipo']);
    if (tipos.isEmpty) {
      throw FormatException('Regra desconhecida: ${dados['tipo']}');
    }
    final tipo = tipos.single;
    for (final campo in [
      'ciclos',
      'segundos',
      'quantidade',
      'extras_retorno',
      'recompensa'
    ]) {
      if (dados[campo] != null && dados[campo] is! int) {
        throw FormatException('O campo $campo precisa ser inteiro.');
      }
    }
    if (dados['ciclos'] != null && (dados['ciclos'] as int) < 0 ||
        dados['segundos'] != null && (dados['segundos'] as int) <= 0) {
      throw const FormatException('Duração inválida.');
    }
    if ([TipoRegra.comprarExtra, TipoRegra.escolherJogadores].contains(tipo) &&
        (dados['quantidade'] as int? ?? 1) < 1) {
      throw const FormatException('A quantidade deve ser positiva.');
    }
    final opcoes = (dados['opcoes'] as List? ?? [])
        .map((opcao) => OpcaoRegra(
              id: opcao['id'] as String,
              rotulo: opcao['rotulo'] as String,
              regras: lerRegras(opcao['regras']),
            ))
        .toList();
    if (tipo == TipoRegra.resposta &&
        (opcoes.isEmpty ||
            opcoes.map((opcao) => opcao.id).toSet().length != opcoes.length)) {
      throw const FormatException('Uma resposta precisa ter opções únicas.');
    }
    return RegraCarta._(
        tipo,
        Map.unmodifiable(dados),
        List.unmodifiable(opcoes),
        List.unmodifiable(lerRegras(dados['ao_usar'])),
        List.unmodifiable(lerRegras(dados['ao_escolher'])));
  }

  static List<RegraCarta> lerRegras(dynamic regras) => (regras as List? ?? [])
      .map(
          (regra) => RegraCarta.deJson(Map<String, dynamic>.from(regra as Map)))
      .toList();
  String texto(String chave, [String padrao = '']) =>
      parametros[chave] as String? ?? padrao;
  int numero(String chave, [int padrao = 0]) =>
      parametros[chave] as int? ?? padrao;
  bool marcado(String chave) => parametros[chave] == true;
  bool get envolveCoins =>
      [TipoRegra.alterarCoins, TipoRegra.trocarCoins, TipoRegra.transferirCoin]
          .contains(tipo) ||
      numero('recompensa') != 0 ||
      aoUsar.any((regra) => regra.envolveCoins) ||
      aoEscolher.any((regra) => regra.envolveCoins) ||
      opcoes.any((opcao) => opcao.regras.any((regra) => regra.envolveCoins));
}

class CartaModel {
  final String id;
  final String baralhoId;
  final String nome;
  final String texto;
  final String categoria;
  final String imagem;
  final List<RegraCarta> regras;
  final List<String> pendencias;
  bool get permitidaNaMistura =>
      baralhoId != 'hipoteticamente' ||
      (nome.trim().toLowerCase() == 'desafio' &&
          !regras.any((regra) => regra.envolveCoins));
  CartaModel(
      {required this.id,
      required this.baralhoId,
      required this.nome,
      required this.texto,
      required this.categoria,
      required this.imagem,
      required List<RegraCarta> regras,
      List<String> pendencias = const []})
      : regras = List.unmodifiable(regras),
        pendencias = List.unmodifiable(pendencias);
  factory CartaModel.deJson(Map<String, dynamic> dados) => CartaModel(
        id: dados['id'] as String,
        baralhoId: dados['baralhoId'] as String,
        nome: dados['nome'] as String,
        texto: dados['texto'] as String,
        categoria: dados['categoria'] as String,
        imagem: dados['imagem'] as String,
        regras: RegraCarta.lerRegras(dados['regras']),
        pendencias: List<String>.from(dados['pendencias'] as List? ?? []),
      );
}
