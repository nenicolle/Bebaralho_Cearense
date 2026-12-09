import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:bebaralho/models/partida_model.dart';
import 'package:bebaralho/models/player_model.dart';
import '../provider/carta_provider.dart';
import 'sorteador_controller.dart';
import 'partida_controller.dart';

class SorteadorProvider extends ChangeNotifier with WidgetsBindingObserver {
  final SorteadorController controller;
  PartidaController? partida;
  ConfiguracaoPartida? configuracao;
  final List<Jogador> _jogadoresSemOrdem = [];
  Timer? _temporizador;
  final DateTime Function() _agora;
  DateTime? _ultimoInstante;
  bool _emPrimeiroPlano = true;
  int? _indiceHistorico;
  SorteadorProvider({CartaProvider? catalogo, DateTime Function()? agora})
      : _agora = agora ?? DateTime.now,
        controller = SorteadorController(catalogo: catalogo) {
    WidgetsBinding.instance.addObserver(this);
  }
  EstadoPartida? get estado => partida?.estado;
  bool get usaCoins => partida?.usaCoins ?? controller.contemHipoteticamente;
  List<String> get _historico => partida == null
      ? controller.cartasEmbaralhadas
          .take(
              controller.cartaAtualIndex + (controller.jogoFinalizado ? 0 : 1))
          .toList()
      : estado!.cartasConsumidas
          .map((id) => controller.catalogo.porId(id).imagem)
          .toList();
  bool get emHistorico => _indiceHistorico != null;
  int get numeroCartaExibida => (_indiceHistorico ?? _historico.length - 1) + 1;
  bool get _encerrada => estado?.encerrada ?? controller.jogoFinalizado;
  bool get partidaEncerrada => _encerrada;
  Iterable<Jogador> get participantes {
    final atual = estado;
    return atual == null ? _jogadoresSemOrdem : atual.roda.map(atual.jogador);
  }

  bool get podeAdicionarParticipante =>
      !_encerrada && !usaCoins && participantes.length < 6;

  bool podeRemoverParticipante(String id) =>
      !_encerrada &&
      (estado == null ||
          (estado!.decisaoPendente == null &&
              participantes.length > 2 &&
              id != estado!.jogadorAtual));

  void adicionarParticipante(String nome) {
    if (!podeAdicionarParticipante || nome.trim().isEmpty) return;
    final jogador = Jogador(nome: nome.trim());
    final atual = partida;
    if (atual == null) {
      _jogadoresSemOrdem.add(jogador);
    } else if (!atual.adicionarJogador(jogador)) {
      return;
    }
    notifyListeners();
  }

  void editarParticipante(String id, {String? nome, String? avatar}) {
    if (_encerrada || nome?.trim() == '' || avatar == '') return;
    final atual = partida;
    if (atual == null) {
      final indice =
          _jogadoresSemOrdem.indexWhere((jogador) => jogador.id == id);
      if (indice < 0) return;
      _jogadoresSemOrdem[indice] = _jogadoresSemOrdem[indice]
          .copiarCom(nome: nome?.trim(), avatar: avatar);
    } else if (!atual.editarJogador(id, nome: nome, avatar: avatar)) {
      return;
    }
    notifyListeners();
  }

  void removerParticipante(String id) {
    if (!podeRemoverParticipante(id)) return;
    final atual = partida;
    if (atual == null) {
      _jogadoresSemOrdem.removeWhere((jogador) => jogador.id == id);
    } else if (!atual.removerJogador(id)) {
      return;
    }
    notifyListeners();
  }

  bool get podeVoltarCarta => !emHistorico && _encerrada
      ? _historico.isNotEmpty
      : (_indiceHistorico ?? _historico.length - 1) > 0;

  String? get imagemCartaAnterior {
    if (!podeVoltarCarta) return null;
    final historico = _historico;
    final indice = !emHistorico && _encerrada
        ? historico.length - 1
        : (_indiceHistorico ?? historico.length - 1) - 1;
    return historico[indice];
  }

  String? get imagemProximaCarta {
    if (!podeAvancar) return null;
    final indiceHistorico = _indiceHistorico;
    if (indiceHistorico != null) {
      final historico = _historico;
      final proximo = indiceHistorico + 1;
      return proximo < historico.length ? historico[proximo] : null;
    }
    final proximo = controller.cartaAtualIndex + (partida == null ? 1 : 0);
    final monte = controller.cartasEmbaralhadas;
    return proximo < monte.length ? monte[proximo] : null;
  }

  bool voltarCarta() {
    if (!podeVoltarCarta) return false;
    _indiceHistorico = !emHistorico && _encerrada
        ? _historico.length - 1
        : (_indiceHistorico ?? _historico.length - 1) - 1;
    notifyListeners();
    return true;
  }

  void voltarAoPresente() {
    _indiceHistorico = null;
    notifyListeners();
  }

  void atualizarCartasSelecionadas(List<String> imagens) {
    controller.atualizarCartasSelecionadas(imagens);
    _indiceHistorico = null;
    partida = null;
    _jogadoresSemOrdem.clear();
    _pararRelogio();
    notifyListeners();
  }

  void trocarBaralho(String novoBaralho) {
    _indiceHistorico = null;
    if (novoBaralho != controller.baralhoAtual) {
      partida = null;
      _jogadoresSemOrdem.clear();
      _pararRelogio();
    }
    controller.trocarBaralho(novoBaralho);
    notifyListeners();
  }

  String get cartaAtual => _indiceHistorico != null
      ? _historico[_indiceHistorico!]
      : partida == null
          ? controller.cartaAtual
          : estado!.cartaAtual?.imagem ?? '';
  void iniciarPartida(ConfiguracaoPartida organizacao) {
    _indiceHistorico = null;
    _jogadoresSemOrdem.clear();
    configuracao = organizacao;
    partida = PartidaController(
        catalogo: controller.catalogo,
        configuracao: organizacao,
        baralhoId: controller.baralhoAtual,
        cartas: controller.idsSelecionados,
        sorteador: controller);
    partida!.comprarCarta();
    _iniciarRelogio();
    notifyListeners();
  }

  void iniciarSemOrdem({List<Jogador> jogadores = const []}) {
    if (controller.contemHipoteticamente) {
      throw StateError('Hipoteticamente exige ordem de jogadores.');
    }
    _pararRelogio();
    _indiceHistorico = null;
    partida = null;
    _jogadoresSemOrdem
      ..clear()
      ..addAll(jogadores);
    controller.embaralharCartas();
    notifyListeners();
  }

  void iniciarMistura(List<String> ids,
      {ConfiguracaoPartida? organizacao,
      bool semOrdem = false,
      List<Jogador> jogadores = const []}) {
    if (ids.isEmpty) throw ArgumentError('Escolha pelo menos uma carta.');
    final cartas = ids.map(controller.catalogo.porId).toList();
    if (semOrdem && cartas.any((c) => c.baralhoId == 'hipoteticamente')) {
      throw ArgumentError('Hipoteticamente exige ordem de jogadores.');
    }
    if (!semOrdem && organizacao == null) {
      throw ArgumentError('Configure os jogadores antes de começar.');
    }
    if (semOrdem) {
      controller.selecionarMistura(ids);
      partida = null;
      _jogadoresSemOrdem
        ..clear()
        ..addAll(jogadores);
      _pararRelogio();
    } else {
      final nova = PartidaController(
          catalogo: controller.catalogo,
          configuracao: organizacao!,
          baralhoId: SorteadorController.idMistura,
          cartas: ids,
          sorteador: controller);
      partida = nova;
      _jogadoresSemOrdem.clear();
      configuracao = organizacao;
      nova.comprarCarta();
      _iniciarRelogio();
    }
    _indiceHistorico = null;
    notifyListeners();
  }

  bool get podeAvancar =>
      emHistorico ||
      (partida == null
          ? !controller.jogoFinalizado
          : !estado!.encerrada &&
              !estado!.aguardandoRetorno &&
              estado!.decisaoPendente == null &&
              estado!.resultadosPendentes.isEmpty &&
              (estado!.cartaAtual == null || estado!.cartaResolvida));
  void proximaCarta() {
    if (_indiceHistorico != null) {
      final proximo = _indiceHistorico! + 1;
      _indiceHistorico = proximo >= _historico.length - 1 ? null : proximo;
      notifyListeners();
      return;
    }
    if (partida == null) {
      controller.proximaCarta();
    } else if (podeAvancar) {
      if (estado!.comprasPendentes > 0) {
        partida!.comprarCarta();
      } else if (partida!.encerrarTurno() &&
          !estado!.encerrada &&
          !estado!.aguardandoRetorno) {
        partida!.comprarCarta();
      }
    }
    notifyListeners();
  }

  void iniciarNovaPartida() {
    _indiceHistorico = null;
    if (partida == null) {
      controller.embaralharCartas();
    } else {
      partida!.reiniciar();
      partida!.comprarCarta();
      _iniciarRelogio();
    }
    notifyListeners();
  }

  void responder(String decisaoId, String opcaoId) {
    if (partida?.responder(decisaoId, opcaoId) == true) notifyListeners();
  }

  void escolherJogadores(String decisaoId, List<String> jogadores) {
    if (partida?.escolherJogadores(decisaoId, jogadores) == true) {
      notifyListeners();
    }
  }

  void atualizarInterface() => notifyListeners();
  void _iniciarRelogio() {
    _pararRelogio();
    if (_emPrimeiroPlano) _ultimoInstante = _agora();
    _temporizador = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (estado?.encerrada == true) {
        _pararRelogio();
        return;
      }
      if (!_emPrimeiroPlano || partida == null) return;
      final instante = _agora();
      final intervalo = instante.difference(_ultimoInstante ?? instante);
      _ultimoInstante = instante;
      if (estado!.cronometros.any((cronometro) =>
              !cronometro.pausado && cronometro.restante > Duration.zero) ||
          estado!.efeitos.any((efeito) => efeito.tempoRestante != null)) {
        partida!.transcorrerTempo(intervalo);
        notifyListeners();
      }
    });
  }

  void _pararRelogio() {
    _temporizador?.cancel();
    _ultimoInstante = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final instante = _agora();
    if (_emPrimeiroPlano && _ultimoInstante != null && partida != null) {
      partida!.transcorrerTempo(instante.difference(_ultimoInstante!));
    }
    _emPrimeiroPlano = state == AppLifecycleState.resumed;
    _ultimoInstante = _emPrimeiroPlano ? instante : null;
  }

  @override
  void dispose() {
    _pararRelogio();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
