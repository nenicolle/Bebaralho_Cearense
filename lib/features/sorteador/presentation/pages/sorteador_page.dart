import 'package:bebaralho/core/theme/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../controller/sorteador_provider.dart';
import '../widgets/carta_widget.dart';
import '../widgets/painel_partida.dart';
import '../../../home/home_page.dart';

class SorteadorPage extends StatefulWidget {
  const SorteadorPage({super.key});

  @override
  State<SorteadorPage> createState() => _SorteadorPageState();
}

class _SorteadorPageState extends State<SorteadorPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _deslizamento = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );
  bool _cartaEmMovimento = false;
  double _deslocamentoArrasto = 0;
  double _inicioAnimacao = 0;
  double _fimAnimacao = 0;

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
        provider.voltarCarta();
      } else {
        provider.proximaCarta();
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SorteadorProvider>();
    final controller = provider.controller;

    return Scaffold(
      backgroundColor: PaletaAplicativo.fundo,
      appBar: AppBar(
        title: const Text('Partida'),
        backgroundColor: PaletaAplicativo.cabecalho,
        actions: [
          if (provider.estado != null)
            PopupMenuButton<String>(
              tooltip: 'Opções da partida',
              onSelected: (opcao) {
                final painel = PainelPartida(provider: provider);
                if (opcao == 'efeitos') {
                  painel.abrirEfeitos(context);
                } else {
                  painel.abrirParticipantes(context);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                    value: 'efeitos', child: Text('Efeitos e cartas')),
                PopupMenuItem(
                    value: 'participantes', child: Text('Participantes')),
              ],
            ),
        ],
        leading: IconButton(
          tooltip: 'Voltar ao início',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomePage()),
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
                    provider.voltarCarta();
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
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                            child: LayoutBuilder(
                              builder: (context, constraints) => ClipRect(
                                child: AnimatedBuilder(
                                  animation: _deslizamento,
                                  builder: (context, child) {
                                    final progresso = Curves.easeInOutCubic
                                        .transform(_deslizamento.value);
                                    final offset = _cartaEmMovimento
                                        ? _inicioAnimacao +
                                            (_fimAnimacao - _inicioAnimacao) *
                                                progresso
                                        : _deslocamentoArrasto;
                                    return Transform.translate(
                                      offset: Offset(
                                          offset * (constraints.maxWidth + 48),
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
                                        borderRadius: BorderRadius.circular(16),
                                        child: provider.cartaAtual.isEmpty
                                            ? const Center(
                                                child: Text(
                                                    'Aguardando o próximo jogador'))
                                            : CartaWidget(
                                                caminhoImagem:
                                                    provider.cartaAtual),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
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
  }
}
