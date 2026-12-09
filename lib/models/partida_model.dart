import 'carta_model.dart';
import 'player_model.dart';

class ConfiguracaoPartida {
  final List<Jogador> jogadores;
  final List<String> roda;
  final List<String> ordem;
  final String primeiroJogador;
  ConfiguracaoPartida(
      {required List<Jogador> jogadores,
      required List<String> roda,
      required List<String> ordem,
      required this.primeiroJogador})
      : jogadores = List.unmodifiable(jogadores),
        roda = List.unmodifiable(roda),
        ordem = List.unmodifiable(ordem) {
    final identificadores = jogadores.map((jogador) => jogador.id).toSet();
    if (jogadores.length < 2 ||
        jogadores.length > 5 ||
        identificadores.length != jogadores.length ||
        !identificadores.contains(primeiroJogador) ||
        roda.length != identificadores.length ||
        ordem.length != identificadores.length ||
        roda.toSet().length != roda.length ||
        ordem.toSet().length != ordem.length ||
        !identificadores.containsAll(roda) ||
        !identificadores.containsAll(ordem)) {
      throw ArgumentError(
          'Configure de 2 a 5 jogadores com roda e ordem válidas.');
    }
  }
}

class DecisaoPartida {
  final String id;
  final String titulo;
  final RegraCarta regra;
  final String jogadorId;
  final Map<String, List<String>> escolhas;
  final List<String> elegiveis;
  final int quantidade;
  DecisaoPartida(
      {required this.id,
      required this.titulo,
      required this.regra,
      required this.jogadorId,
      required this.escolhas,
      this.elegiveis = const [],
      this.quantidade = 1});
}

class EfeitoPartida {
  final String id;
  final String cartaId;
  final String jogadorId;
  final String descricao;
  final int? cicloTermino;
  Duration? tempoRestante;
  final bool afastamento;
  final bool imune;
  final bool proximaParticipacao;
  final int extrasRetorno;
  final int recompensa;
  EfeitoPartida(
      {required this.id,
      required this.cartaId,
      required this.jogadorId,
      required this.descricao,
      this.cicloTermino,
      this.tempoRestante,
      this.afastamento = false,
      this.imune = false,
      this.proximaParticipacao = false,
      this.extrasRetorno = 0,
      this.recompensa = 0});
}

class CartaGuardada {
  final String id;
  final CartaModel carta;
  String jogadorId;
  final bool transferivel;
  final List<RegraCarta> aoUsar;
  CartaGuardada(
      {required this.id,
      required this.carta,
      required this.jogadorId,
      required this.transferivel,
      required this.aoUsar});
}

class CronometroPartida {
  final String id;
  final String descricao;
  Duration restante;
  bool pausado;
  CronometroPartida(
      {required this.id,
      required this.descricao,
      required this.restante,
      this.pausado = false});
}

class EstadoPartida {
  final List<Jogador> jogadores;
  final List<String> roda;
  final Map<String, int> coins;
  final List<String> cartasConsumidas = [];
  final List<EfeitoPartida> efeitos = [];
  final List<EfeitoPartida> resultadosPendentes = [];
  final List<CartaGuardada> cartasGuardadas = [];
  final List<CronometroPartida> cronometros = [];
  final List<String> avisos = [];
  String jogadorAtual;
  int comprasPendentes = 1;
  int comprasNaoAtendidas = 0;
  int ciclo = 0;
  CartaModel? cartaAtual;
  DecisaoPartida? decisaoPendente;
  bool cartaResolvida = false;
  bool turnoComprou = false;
  bool aguardandoRetorno = false;
  bool encerrada = false;
  String? vencedor;
  String? motivoEncerramento;
  EstadoPartida(ConfiguracaoPartida configuracao)
      : jogadores = List.of(configuracao.jogadores),
        roda = List.of(configuracao.roda),
        jogadorAtual = configuracao.primeiroJogador,
        coins = {for (final jogador in configuracao.jogadores) jogador.id: 0};
  Jogador jogador(String id) =>
      jogadores.firstWhere((jogador) => jogador.id == id);
}
