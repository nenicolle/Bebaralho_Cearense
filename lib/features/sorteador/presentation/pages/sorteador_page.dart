import 'dart:async';

import 'package:bebaralho/core/theme/theme.dart';
import 'package:bebaralho/core/tutorial_pagina.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../../controller/sorteador_provider.dart';
import '../widgets/carta_widget.dart';
import '../widgets/painel_partida.dart';
import '../../../home/home_page.dart' show HomePage;
import 'deck_start_page.dart' show WaveClipper;

class SorteadorPage extends StatefulWidget {
  const SorteadorPage({super.key});

  @override
  State<SorteadorPage> createState() => _SorteadorPageState();
}

class _SorteadorPageState extends State<SorteadorPage>
    with SingleTickerProviderStateMixin {
  static const _arquivoSomCarta = 'assets/sons/passar-a-carta.mp3';

  late final AnimationController _deslizamento = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );
  bool _cartaEmMovimento = false;
  double _deslocamentoArrasto = 0;
  double _inicioAnimacao = 0;
  double _fimAnimacao = 0;
  VideoPlayerController? _somCarta;
  Future<VideoPlayerController?>? _carregamentoSomCarta;

  Future<VideoPlayerController?> _carregarSomCarta() async {
    final manifesto = await AssetManifest.loadFromAssetBundle(rootBundle);
    if (!mounted || !manifesto.listAssets().contains(_arquivoSomCarta)) {
      return null;
    }
    final som = VideoPlayerController.asset(
      _arquivoSomCarta,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _somCarta = som;
    await som.initialize();
    return som;
  }

  Future<void> _tocarSomCarta() async {
    try {
      final som = await (_carregamentoSomCarta ??= _carregarSomCarta());
      if (!mounted || som == null) return;
      await som.seekTo(Duration.zero);
      if (mounted) await som.play();
    } catch (erro) {
      if (mounted) debugPrint('Erro ao tocar o som da carta: $erro');
    }
  }

  Future<void> _devolverCarta() async {
    if (_cartaEmMovimento || _deslocamentoArrasto == 0) return;
    setState(() {
      _cartaEmMovimento = true;
      _inicioAnimacao = _deslocamentoArrasto;
      _fimAnimacao = 0;
    });
    try {
      await _deslizamento.forward(from: 0).orCancel;
    } on TickerCanceled {
      // A animação é interrompida ao fechar a tela.
    } finally {
      _reiniciarMovimento();
    }
  }

  void _reiniciarMovimento() {
    if (!mounted) return;
    setState(() {
      _cartaEmMovimento = false;
      _deslocamentoArrasto = 0;
      _inicioAnimacao = 0;
      _fimAnimacao = 0;
      _deslizamento.reset();
    });
  }

  Future<void> _moverCarta(SorteadorProvider provider,
      {bool voltar = false}) async {
    if (_cartaEmMovimento ||
        (voltar ? !provider.podeVoltarCarta : !provider.podeAvancar)) {
      return;
    }
    setState(() {
      _cartaEmMovimento = true;
      _inicioAnimacao = _deslocamentoArrasto;
      _fimAnimacao = voltar ? 1 : -1;
    });
    try {
      await _deslizamento.forward(from: 0).orCancel;
      if (!mounted) return;
      if (voltar) {
        if (provider.voltarCarta()) unawaited(_tocarSomCarta());
      } else {
        final numeroAnterior = provider.numeroCartaExibida;
        final imagemAnterior = provider.cartaAtual;
        provider.proximaCarta();
        if (provider.numeroCartaExibida != numeroAnterior ||
            provider.cartaAtual != imagemAnterior ||
            (!provider.emHistorico &&
                (provider.estado?.encerrada ??
                    provider.controller.jogoFinalizado))) {
          unawaited(_tocarSomCarta());
        }
      }
      if (!(provider.estado?.encerrada ?? provider.controller.jogoFinalizado)) {
        setState(() {
          _inicioAnimacao = voltar ? -1 : 1;
          _fimAnimacao = 0;
        });
        await _deslizamento.forward(from: 0).orCancel;
      }
    } on TickerCanceled {
      // A tela pode ser fechada enquanto a carta está em movimento.
    } finally {
      _reiniciarMovimento();
    }
  }

  @override
  void dispose() {
    _deslizamento.dispose();
    unawaited(_somCarta?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SorteadorProvider>();
    final controller = provider.controller;

    final pagina = Scaffold(
      backgroundColor: PaletaAplicativo.fundo,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(126),
        child: ClipPath(
          clipper: WaveClipper(),
          child: AppBar(
            toolbarHeight: 80,
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(46),
              child: SizedBox(height: 46),
            ),
            leadingWidth: 72,
            titleSpacing: 0,
            elevation: 0,
            scrolledUnderElevation: 0,
            foregroundColor: Colors.white,
            title: const Text('Partida',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: AppTheme.tamanhoTituloCabecalho,
                    fontWeight: FontWeight.bold)),
            backgroundColor: PaletaAplicativo.cabecalho,
            actions: [
              PopupMenuButton<String>(
                key: const ValueKey('menu_da_partida'),
                icon:
                    const Icon(Icons.more_vert, color: Colors.white, size: 30),
                tooltip: 'Opções da partida',
                onSelected: (opcao) {
                  final painel = PainelPartida(provider: provider);
                  if (opcao == 'efeitos') {
                    painel.abrirEfeitos(context);
                  } else {
                    painel.abrirParticipantes(context);
                  }
                },
                itemBuilder: (_) => [
                  if (provider.estado != null)
                    const PopupMenuItem(
                        value: 'efeitos', child: Text('Efeitos e cartas')),
                  const PopupMenuItem(
                      value: 'participantes', child: Text('Participantes')),
                ],
              ),
            ],
            leading: IconButton(
              tooltip: 'Voltar ao início',
              icon: const Icon(Icons.arrow_back, color: Colors.white, size: 30),
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const HomePage()),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: !provider.emHistorico &&
                (provider.estado?.encerrada ?? controller.jogoFinalizado)
            ? GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (_) => _deslocamentoArrasto = 0,
                onHorizontalDragCancel: () => _deslocamentoArrasto = 0,
                onHorizontalDragUpdate: (detalhes) =>
                    _deslocamentoArrasto += detalhes.delta.dx,
                onHorizontalDragEnd: (detalhes) {
                  if (_deslocamentoArrasto > 80 ||
                      (detalhes.primaryVelocity ?? 0) > 500) {
                    if (provider.voltarCarta()) unawaited(_tocarSomCarta());
                  }
                  _deslocamentoArrasto = 0;
                },
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle_outline, size: 64),
                        const SizedBox(height: 16),
                        Text(
                          provider.estado?.motivoEncerramento ??
                              'Todas as cartas foram jogadas',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          provider.estado?.vencedor != null
                              ? 'Parabéns! A partida terminou por vitória.'
                              : 'A partida terminou. Comece uma nova partida para jogar novamente com as cartas escolhidas.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: provider.iniciarNovaPartida,
                          child: const Text('Nova partida'),
                        ),
                      ],
                    ),
                  ),
                ))
            : DecoratedBox(
                decoration: const BoxDecoration(
                    gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [PaletaAplicativo.fundo, PaletaAplicativo.superficie],
                )),
                child: Column(
                  children: [
                    if (provider.estado != null && !provider.emHistorico)
                      IndicadorTurno(provider: provider),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, area) => GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onHorizontalDragUpdate: (detalhes) {
                            if (_cartaEmMovimento) return;
                            if (detalhes.delta.dx < 0 &&
                                    !provider.podeAvancar ||
                                detalhes.delta.dx > 0 &&
                                    !provider.podeVoltarCarta) {
                              return;
                            }
                            final percurso = area.maxWidth + 24;
                            setState(() {
                              _deslocamentoArrasto = (_deslocamentoArrasto +
                                      detalhes.delta.dx / percurso)
                                  .clamp(-0.95, 0.95);
                            });
                          },
                          onHorizontalDragCancel: _devolverCarta,
                          onHorizontalDragEnd: (detalhes) {
                            if (_cartaEmMovimento) return;
                            if (provider.podeVoltarCarta &&
                                (_deslocamentoArrasto > 0.22 ||
                                    _deslocamentoArrasto > 0 &&
                                        (detalhes.primaryVelocity ?? 0) >
                                            500)) {
                              _moverCarta(provider, voltar: true);
                            } else if (provider.podeAvancar &&
                                (_deslocamentoArrasto < -0.22 ||
                                    (_deslocamentoArrasto < 0 &&
                                        (detalhes.primaryVelocity ?? 0) <
                                            -500))) {
                              _moverCarta(provider);
                            } else {
                              _devolverCarta();
                            }
                          },
                          child: Stack(
                            key: const ValueKey('cartas_da_partida'),
                            fit: StackFit.expand,
                            children: [
                              if (provider.imagemCartaAnterior
                                  case final imagem?)
                                _BordaCarta(imagem: imagem, esquerda: true),
                              if (provider.imagemProximaCarta
                                  case final imagem?)
                                _BordaCarta(imagem: imagem, esquerda: false),
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(18, 12, 18, 8),
                                child: LayoutBuilder(
                                  builder: (context, constraints) => ClipRect(
                                    child: AnimatedBuilder(
                                      animation: _deslizamento,
                                      builder: (context, child) {
                                        final progresso = Curves.easeInOutCubic
                                            .transform(_deslizamento.value);
                                        final offset = _cartaEmMovimento
                                            ? _inicioAnimacao +
                                                (_fimAnimacao -
                                                        _inicioAnimacao) *
                                                    progresso
                                            : _deslocamentoArrasto;
                                        return Transform.translate(
                                          offset: Offset(
                                              offset *
                                                  (constraints.maxWidth + 48),
                                              0),
                                          child: Transform.rotate(
                                            angle: offset * 0.14,
                                            child: child,
                                          ),
                                        );
                                      },
                                      child: Center(
                                        child: AspectRatio(
                                          aspectRatio: 2 / 3,
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            child: provider.cartaAtual.isEmpty
                                                ? const Center(
                                                    child: Text(
                                                        'Aguardando o próximo jogador'))
                                                : CartaWidget(
                                                    parallax: true,
                                                    caminhoImagem:
                                                        provider.cartaAtual),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (provider.estado != null && !provider.emHistorico)
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                  maxHeight:
                                      MediaQuery.sizeOf(context).height * 0.38),
                              child: SingleChildScrollView(
                                  child: PainelPartida(provider: provider)),
                            ),
                          Text(
                              'Carta ${provider.numeroCartaExibida} de ${controller.cartasEmbaralhadas.length}'),
                        ],
                      ),
                    ),
                  ],
                )),
      ),
    );
    return TutorialPagina(
      pagina: 'partida',
      dicas: const [
        (
          alvo: 'cartas_da_partida',
          titulo: 'Passe ou reveja uma carta',
          texto:
              'Deslize para a esquerda para avançar ou para a direita para rever a anterior.'
        ),
        (
          alvo: 'menu_da_partida',
          titulo: 'Opções da partida',
          texto:
              'Veja os participantes, os efeitos ativos e as cartas guardadas.'
        ),
      ],
      child: pagina,
    );
  }
}

class _BordaCarta extends StatelessWidget {
  const _BordaCarta({required this.imagem, required this.esquerda});

  final String imagem;
  final bool esquerda;

  @override
  Widget build(BuildContext context) {
    const canto = Radius.circular(10);
    return IgnorePointer(
      child: Align(
        alignment: esquerda ? Alignment.centerLeft : Alignment.centerRight,
        child: FractionallySizedBox(
          heightFactor: 0.78,
          child: ClipRRect(
            borderRadius: esquerda
                ? const BorderRadius.horizontal(right: canto)
                : const BorderRadius.horizontal(left: canto),
            child: Image.asset(
              imagem,
              width: 12,
              height: double.infinity,
              fit: BoxFit.cover,
              alignment:
                  esquerda ? Alignment.centerRight : Alignment.centerLeft,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    );
  }
}
