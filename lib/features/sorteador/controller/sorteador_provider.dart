import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:bebaralho/models/partida_model.dart';
import '../provider/carta_provider.dart';
import 'sorteador_controller.dart';
import 'partida_controller.dart';

class SorteadorProvider extends ChangeNotifier with WidgetsBindingObserver {
  final SorteadorController controller;
  PartidaController? partida;
  ConfiguracaoPartida? configuracao;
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
  bool get podeVoltarCarta => !emHistorico && _encerrada
      ? _historico.isNotEmpty
      : (_indiceHistorico ?? _historico.length - 1) > 0;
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
    _pararRelogio();
    notifyListeners();
  }

  void trocarBaralho(String novoBaralho) {
    _indiceHistorico = null;
    if (novoBaralho != controller.baralhoAtual) {
      partida = null;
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
