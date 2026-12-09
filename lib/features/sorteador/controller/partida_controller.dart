import 'dart:collection';
import 'dart:math';
import 'package:bebaralho/models/carta_model.dart';
import 'package:bebaralho/models/partida_model.dart';
import 'package:bebaralho/models/player_model.dart';
import '../provider/carta_provider.dart';
import 'sorteador_controller.dart';
import 'turnos_controller.dart';
import 'efeitos_controller.dart';

class _AplicacaoRegra {
  final RegraCarta regra;
  final CartaModel carta;
  final String jogadorId;
  final Map<String, List<String>> escolhas;
  _AplicacaoRegra(this.regra, this.carta, this.jogadorId, this.escolhas);
}

class PartidaController {
  final CartaProvider catalogo;
  final ConfiguracaoPartida configuracao;
  final String baralhoId;
  final bool usaCoins;
  final SorteadorController sorteador;
  final EfeitosController efeitos = EfeitosController();
  late TurnosController turnos;
  late EstadoPartida estado;
  final Queue<_AplicacaoRegra> _fila = Queue();
  _AplicacaoRegra? _aplicacaoPendente;
  int _sequencia = 0;
  final Map<String, int> _extrasRetorno = {};

  PartidaController(
      {required this.catalogo,
      required this.configuracao,
      required this.baralhoId,
      required List<String> cartas,
      bool embaralhar = true,
      SorteadorController? sorteador})
      : usaCoins = baralhoId == 'hipoteticamente',
        sorteador = sorteador ?? SorteadorController(catalogo: catalogo) {
    if (baralhoId == SorteadorController.idMistura) {
      this.sorteador.selecionarMistura(cartas, embaralhar: embaralhar);
    } else {
      this.sorteador.trocarBaralho(baralhoId);
      this.sorteador.selecionarIds(cartas, embaralhar: embaralhar);
    }
    _novoEstado();
  }
  String _id(String prefixo) => '${prefixo}_${_sequencia++}';
  void _novoEstado() {
    estado = EstadoPartida(configuracao);
    turnos = TurnosController(
        ordem: configuracao.ordem,
        primeiroJogador: configuracao.primeiroJogador);
    _fila.clear();
    _aplicacaoPendente = null;
    _extrasRetorno.clear();
  }

  void reiniciar({bool embaralhar = true}) {
    // Configuração atual preserva entradas/saídas e a roda vigente.
    final jogadores = List.of(estado.jogadores);
    final roda = List.of(estado.roda);
    final ordem = List.of(turnos.ordem);
    final primeiro = turnos.primeiroJogador;
    sorteador.embaralharCartas(embaralhar: embaralhar);
    _novoEstado();
    estado = EstadoPartida(ConfiguracaoPartida(
        jogadores: jogadores,
        roda: roda,
        ordem: ordem,
        primeiroJogador: primeiro));
    turnos = TurnosController(ordem: ordem, primeiroJogador: primeiro);
  }

  bool comprarCarta() {
    if (estado.encerrada ||
        estado.aguardandoRetorno ||
        estado.decisaoPendente != null ||
        estado.comprasPendentes == 0 ||
        !estado.cartaResolvida && estado.cartaAtual != null) {
      return false;
    }
    final carta = sorteador.comprarProximaCarta();
    if (carta == null) {
      estado.comprasNaoAtendidas += estado.comprasPendentes;
      estado.comprasPendentes = 0;
      estado.avisos.add('Não há cartas para atender às compras restantes.');
      return false;
    }
    estado.comprasPendentes--;
    estado.cartaAtual = carta;
    estado.turnoComprou = true;
    estado.cartaResolvida = false;
    estado.cartasConsumidas.add(carta.id);
    if (carta.pendencias.isNotEmpty) {
      estado.avisos
          .add('Carta com revisão pendente: ${carta.pendencias.join('; ')}');
      estado.cartaResolvida = true;
      return true;
    }
    final escolhas = <String, List<String>>{};
    _fila.addAll(carta.regras.map((regra) =>
        _AplicacaoRegra(regra, carta, estado.jogadorAtual, escolhas)));
    _processarFila();
    return true;
  }

  List<String> _alvos(_AplicacaoRegra aplicacao, String referencia) {
    switch (referencia) {
      case 'atual':
        return [aplicacao.jogadorId];
      case 'todos':
        return estado.jogadores.map((jogador) => jogador.id).toList();
      case 'outros':
        return estado.jogadores
            .where((jogador) => jogador.id != aplicacao.jogadorId)
            .map((jogador) => jogador.id)
            .toList();
      default:
        return aplicacao.escolhas[referencia] ?? [];
    }
  }

  List<String> _alvosAtivos(_AplicacaoRegra aplicacao, String referencia) =>
      _alvos(aplicacao, referencia)
          .where((id) =>
              estado.coins.containsKey(id) && !efeitos.estaImune(estado, id))
          .toList();

  void _processarFila() {
    while (_fila.isNotEmpty &&
        estado.decisaoPendente == null &&
        !estado.encerrada) {
      final aplicacao = _fila.removeFirst();
      final regra = aplicacao.regra;
      final alvos = _alvosAtivos(aplicacao, regra.texto('alvo', 'atual'));
      switch (regra.tipo) {
        case TipoRegra.orientacao:
          break;
        case TipoRegra.resposta:
          _pedirDecisao(aplicacao);
        case TipoRegra.escolherJogadores:
          final elegiveis = estado.jogadores
              .where((jogador) =>
                  (regra.marcado('incluir_atual') ||
                      jogador.id != aplicacao.jogadorId) &&
                  !efeitos.estaImune(estado, jogador.id))
              .map((jogador) => jogador.id)
              .toList();
          if (elegiveis.isEmpty && !regra.marcado('permitir_beber')) {
            aplicacao.escolhas[regra.texto('chave', 'alvo')] = [];
            estado.avisos.add('Não há jogadores elegíveis para esta escolha.');
          } else {
            final solicitados = regra.numero('quantidade', 1);
            _pedirDecisao(aplicacao,
                elegiveis: elegiveis,
                quantidade: regra.marcado('quantidade_variavel')
                    ? min(elegiveis.length, solicitados)
                    : elegiveis.length < solicitados
                        ? 1
                        : solicitados);
          }
        case TipoRegra.afastar:
        case TipoRegra.efeitoTemporario:
          for (final alvo in alvos) {
            final afastamento = regra.tipo == TipoRegra.afastar;
            final ciclos = regra.numero('ciclos');
            final segundos = regra.numero('segundos');
            estado.efeitos.add(EfeitoPartida(
              id: _id('efeito'),
              cartaId: aplicacao.carta.id,
              jogadorId: alvo,
              descricao: regra.texto('descricao',
                  regra.marcado('imune') ? 'Pedra: sem interação' : 'Afastado'),
              cicloTermino: ciclos > 0 ? turnos.ciclo + ciclos : null,
              tempoRestante: segundos > 0 ? Duration(seconds: segundos) : null,
              afastamento: afastamento,
              imune: regra.marcado('imune'),
              proximaParticipacao: regra.marcado('proxima_participacao'),
              extrasRetorno: regra.numero('extras_retorno'),
              recompensa: regra.numero('recompensa'),
            ));
            if (afastamento &&
                alvo == estado.jogadorAtual &&
                !regra.marcado('proxima_participacao')) {
              estado.comprasPendentes = 0;
            }
          }
        case TipoRegra.inverterSentido:
          turnos.inverter();
        case TipoRegra.comprarExtra:
          if (!efeitos.estaAfastado(estado, aplicacao.jogadorId) ||
              estado.efeitos
                  .where((efeito) =>
                      efeito.jogadorId == aplicacao.jogadorId &&
                      efeito.afastamento)
                  .every((efeito) => efeito.proximaParticipacao)) {
            estado.comprasPendentes += regra.numero('quantidade', 1);
          }
        case TipoRegra.alterarCoins:
          for (final alvo in alvos) {
            ajustarCoins(alvo, regra.numero('quantidade'));
          }
        case TipoRegra.escolherProximo:
          if (alvos.isNotEmpty) turnos.escolherProximo(alvos.first);
        case TipoRegra.trocarPosicoes:
          if (alvos.isNotEmpty) {
            final origem = estado.roda.indexOf(aplicacao.jogadorId);
            final destino = estado.roda.indexOf(alvos.first);
            final temporario = estado.roda[origem];
            estado.roda[origem] = estado.roda[destino];
            estado.roda[destino] = temporario;
          }
        case TipoRegra.trocarCoins:
          if (alvos.isNotEmpty &&
              !efeitos.estaImune(estado, aplicacao.jogadorId)) {
            final temporario = estado.coins[aplicacao.jogadorId]!;
            estado.coins[aplicacao.jogadorId] = estado.coins[alvos.first]!;
            estado.coins[alvos.first] = temporario;
            _verificarVitoria();
          }
        case TipoRegra.transferirCoin:
          final origens = _alvosAtivos(aplicacao, regra.texto('origem'));
          final destinos = _alvosAtivos(aplicacao, regra.texto('destino'));
          if (origens.isNotEmpty &&
              destinos.isNotEmpty &&
              estado.coins[origens.first]! > 0) {
            ajustarCoins(origens.first, -1);
            ajustarCoins(destinos.first, 1);
          }
        case TipoRegra.guardarCarta:
          estado.cartasGuardadas.add(CartaGuardada(
              id: _id('guardada'),
              carta: aplicacao.carta,
              jogadorId: aplicacao.jogadorId,
              transferivel: regra.marcado('transferivel'),
              aoUsar: regra.aoUsar));
        case TipoRegra.cronometro:
          // Cronômetros visuais desativados a pedido do usuário.
          // estado.cronometros.add(CronometroPartida(
          //     id: _id('cronometro'),
          //     descricao: regra.texto('descricao', aplicacao.carta.nome),
          //     restante: Duration(seconds: regra.numero('segundos'))));
          break;
      }
    }
    if (_fila.isEmpty && estado.decisaoPendente == null) {
      estado.cartaResolvida = true;
    }
  }

  void _pedirDecisao(_AplicacaoRegra aplicacao,
      {List<String> elegiveis = const [], int quantidade = 1}) {
    _aplicacaoPendente = aplicacao;
    estado.decisaoPendente = DecisaoPartida(
        id: _id('decisao'),
        titulo: aplicacao.regra.texto('titulo', 'Escolha uma opção'),
        regra: aplicacao.regra,
        jogadorId: aplicacao.jogadorId,
        escolhas: aplicacao.escolhas,
        elegiveis: elegiveis,
        quantidade: quantidade);
  }

  bool responder(String decisaoId, String opcaoId) {
    final decisao = estado.decisaoPendente;
    if (!estado.encerrada &&
        decisao != null &&
        decisao.id == decisaoId &&
        decisao.regra.tipo == TipoRegra.escolherJogadores &&
        decisao.regra.marcado('permitir_beber') &&
        opcaoId == 'beber') {
      decisao.escolhas[decisao.regra.texto('chave', 'alvo')] = [];
      estado.decisaoPendente = null;
      _aplicacaoPendente = null;
      _processarFila();
      return true;
    }
    if (estado.encerrada ||
        decisao == null ||
        decisao.id != decisaoId ||
        decisao.regra.tipo != TipoRegra.resposta) {
      return false;
    }
    final opcoes = decisao.regra.opcoes.where((opcao) => opcao.id == opcaoId);
    if (opcoes.isEmpty) return false;
    final aplicacao = _aplicacaoPendente!;
    for (final regra in opcoes.single.regras.reversed) {
      _fila.addFirst(_AplicacaoRegra(
          regra, aplicacao.carta, aplicacao.jogadorId, aplicacao.escolhas));
    }
    estado.decisaoPendente = null;
    _aplicacaoPendente = null;
    _processarFila();
    return true;
  }

  bool escolherJogadores(String decisaoId, List<String> jogadores) {
    final decisao = estado.decisaoPendente;
    if (estado.encerrada ||
        decisao == null ||
        decisao.id != decisaoId ||
        decisao.regra.tipo != TipoRegra.escolherJogadores ||
        jogadores.toSet().length != jogadores.length ||
        (decisao.regra.marcado('quantidade_variavel')
            ? jogadores.isEmpty || jogadores.length > decisao.quantidade
            : jogadores.length != decisao.quantidade) ||
        !decisao.elegiveis.toSet().containsAll(jogadores)) {
      return false;
    }
    decisao.escolhas[decisao.regra.texto('chave', 'alvo')] = List.of(jogadores);
    final aplicacao = _aplicacaoPendente!;
    for (final regra in decisao.regra.aoEscolher.reversed) {
      _fila.addFirst(_AplicacaoRegra(
          regra, aplicacao.carta, aplicacao.jogadorId, aplicacao.escolhas));
    }
    estado.decisaoPendente = null;
    _aplicacaoPendente = null;
    _processarFila();
    return true;
  }

  bool encerrarTurno() {
    if (estado.encerrada ||
        estado.aguardandoRetorno ||
        !estado.turnoComprou ||
        !estado.cartaResolvida ||
        estado.decisaoPendente != null ||
        estado.comprasPendentes > 0 ||
        estado.resultadosPendentes.isNotEmpty) {
      return false;
    }
    if (sorteador.jogoFinalizado) {
      _encerrar('Todas as cartas foram jogadas');
      return true;
    }
    estado.turnoComprou = false;
    _avancarTurno();
    return true;
  }

  void _avancarTurno() {
    final maiorDuracao = estado.efeitos.fold<int>(
        0,
        (maior, efeito) =>
            max(maior, (efeito.cicloTermino ?? turnos.ciclo) - turnos.ciclo));
    final limite = turnos.ordem.length * (maiorDuracao + 3);
    for (var tentativa = 0; tentativa < limite; tentativa++) {
      final candidato = turnos.avancarPosicao();
      estado.ciclo = turnos.ciclo;
      _registrarExpirados(
          efeitos.expirar(estado, turnos.ciclo, participante: candidato));
      final programados = estado.efeitos
          .where((efeito) =>
              efeito.jogadorId == candidato && efeito.proximaParticipacao)
          .toList();
      if (programados.isNotEmpty) {
        estado.efeitos.removeWhere(programados.contains);
        continue;
      }
      if (!efeitos.estaAfastado(estado, candidato)) {
        estado.jogadorAtual = candidato;
        estado.comprasPendentes = 1 + (_extrasRetorno.remove(candidato) ?? 0);
        estado.cartaAtual = null;
        estado.cartaResolvida = false;
        estado.aguardandoRetorno = false;
        return;
      }
    }
    estado.aguardandoRetorno = true;
    estado.avisos.add(
        'Todos estão afastados. Aguardando o fim dos afastamentos temporizados.');
  }

  bool ajustarCoins(String jogadorId, int quantidade) {
    if (estado.encerrada ||
        !estado.coins.containsKey(jogadorId) ||
        efeitos.estaImune(estado, jogadorId)) {
      return false;
    }
    estado.coins[jogadorId] = max(0, estado.coins[jogadorId]! + quantidade);
    _verificarVitoria();
    return true;
  }

  void _verificarVitoria() {
    if (!usaCoins) return;
    final vencedores =
        estado.coins.entries.where((entrada) => entrada.value >= 7);
    if (vencedores.isNotEmpty) {
      estado.vencedor = vencedores.first.key;
      _encerrar('${estado.jogador(estado.vencedor!).nome} venceu com 7 coins!');
    }
  }

  void _encerrar(String motivo) {
    estado.encerrada = true;
    estado.motivoEncerramento = motivo;
    estado.decisaoPendente = null;
    _fila.clear();
    _aplicacaoPendente = null;
  }

  bool usarCartaGuardada(String identificador) {
    if (estado.encerrada) return false;
    final cartas =
        estado.cartasGuardadas.where((carta) => carta.id == identificador);
    if (cartas.isEmpty || efeitos.estaImune(estado, cartas.first.jogadorId)) {
      return false;
    }
    final guardada = cartas.first;
    estado.cartasGuardadas.remove(guardada);
    estado.avisos.add(
        '${estado.jogador(guardada.jogadorId).nome} usou ${guardada.carta.nome}: ${guardada.carta.texto}');
    _fila.addAll(guardada.aoUsar.map((regra) =>
        _AplicacaoRegra(regra, guardada.carta, guardada.jogadorId, {})));
    _processarFila();
    return true;
  }

  bool transferirCartaGuardada(String identificador, String destinatario) {
    if (estado.encerrada ||
        !estado.coins.containsKey(destinatario) ||
        efeitos.estaImune(estado, destinatario)) {
      return false;
    }
    final cartas = estado.cartasGuardadas
        .where((carta) => carta.id == identificador && carta.transferivel);
    if (cartas.isEmpty || efeitos.estaImune(estado, cartas.first.jogadorId)) {
      return false;
    }
    cartas.first.jogadorId = destinatario;
    return true;
  }

  void transcorrerTempo(Duration intervalo) {
    if (estado.encerrada || intervalo <= Duration.zero) return;
    efeitos.transcorrer(estado, intervalo);
    for (final cronometro in estado.cronometros) {
      if (!cronometro.pausado) {
        final restante = cronometro.restante - intervalo;
        cronometro.restante = restante.isNegative ? Duration.zero : restante;
      }
    }
    _registrarExpirados(efeitos.expirar(estado, turnos.ciclo));
    if (estado.aguardandoRetorno &&
        estado.jogadores
            .any((jogador) => !efeitos.estaAfastado(estado, jogador.id))) {
      _avancarTurno();
    }
  }

  void _registrarExpirados(List<EfeitoPartida> expirados) {
    for (final efeito in expirados) {
      _extrasRetorno.update(
          efeito.jogadorId, (total) => total + efeito.extrasRetorno,
          ifAbsent: () => efeito.extrasRetorno);
    }
  }

  bool confirmarResultadoEfeito(String identificador, bool cumpriu) {
    if (estado.encerrada) return false;
    final resultados = estado.resultadosPendentes
        .where((efeito) => efeito.id == identificador);
    if (resultados.isEmpty) return false;
    final efeito = resultados.first;
    estado.resultadosPendentes.remove(efeito);
    if (cumpriu) ajustarCoins(efeito.jogadorId, efeito.recompensa);
    return true;
  }

  bool adicionarJogador(Jogador jogador) {
    if (estado.encerrada ||
        usaCoins ||
        estado.jogadores.length >= 6 ||
        estado.coins.containsKey(jogador.id)) {
      return false;
    }
    estado.jogadores.add(jogador);
    estado.roda.add(jogador.id);
    turnos.ordem.add(jogador.id);
    estado.coins[jogador.id] = 0;
    return true;
  }

  bool editarJogador(String identificador, {String? nome, String? avatar}) {
    final nomeEditado = nome?.trim();
    if (estado.encerrada || nomeEditado == '' || avatar == '') return false;
    final indice =
        estado.jogadores.indexWhere((jogador) => jogador.id == identificador);
    if (indice < 0) return false;
    final jogador = estado.jogadores[indice];
    final editado = jogador.copiarCom(nome: nomeEditado, avatar: avatar);
    if (editado.nome == jogador.nome && editado.avatar == jogador.avatar) {
      return false;
    }
    estado.jogadores[indice] = editado;
    return true;
  }

  bool removerJogador(String identificador) {
    if (estado.encerrada ||
        estado.decisaoPendente != null ||
        estado.jogadores.length <= 2 ||
        !estado.coins.containsKey(identificador) ||
        identificador == estado.jogadorAtual) {
      return false;
    }
    estado.jogadores.removeWhere((jogador) => jogador.id == identificador);
    estado.roda.remove(identificador);
    turnos.removerJogador(identificador);
    estado.coins.remove(identificador);
    estado.efeitos.removeWhere((efeito) => efeito.jogadorId == identificador);
    estado.resultadosPendentes
        .removeWhere((efeito) => efeito.jogadorId == identificador);
    estado.cartasGuardadas
        .removeWhere((carta) => carta.jogadorId == identificador);
    if (turnos.primeiroJogador == identificador) {
      turnos.primeiroJogador = turnos.ordem.first;
    }
    return true;
  }
}
