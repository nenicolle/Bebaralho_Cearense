import 'package:bebaralho/core/theme/theme.dart';
import 'package:bebaralho/core/tutorial_pagina.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:bebaralho/features/sorteador/controller/sorteador_provider.dart';
import 'package:bebaralho/features/sorteador/presentation/pages/deck_selection_page.dart';
import 'package:bebaralho/features/sorteador/presentation/pages/sorteador_page.dart';
import 'package:bebaralho/models/partida_model.dart';
import 'player_selection.dart';

class DeckStartPage extends StatefulWidget {
  final String baralhoSelecionado;

  const DeckStartPage({super.key, required this.baralhoSelecionado});

  @override
  State<DeckStartPage> createState() => _DeckStartPageState();
}

class _DeckStartPageState extends State<DeckStartPage> {
  bool _iniciando = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      context
          .read<SorteadorProvider>()
          .trocarBaralho(widget.baralhoSelecionado);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<SorteadorProvider>();

    Future<void> iniciarJogo() async {
      if (_iniciando) return;
      setState(() => _iniciando = true);
      final configuracao = await Navigator.of(context).push<Object>(
        MaterialPageRoute(
            builder: (_) => PlayerSelectionPage(
                configurarPartida: true,
                baralhoSelecionado: widget.baralhoSelecionado)),
      );
      if (!context.mounted) return;
      setState(() => _iniciando = false);
      if (configuracao is PreparacaoSemOrdem) {
        provider.iniciarSemOrdem(jogadores: configuracao.jogadores);
      } else if (configuracao is ConfiguracaoPartida) {
        provider.iniciarPartida(configuracao);
      } else {
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const SorteadorPage()),
      );
    }

    void goToCardSelection() {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              DeckSelectionPage(baralhoSelecionado: widget.baralhoSelecionado),
        ),
      );
    }

    final pagina = Scaffold(
      backgroundColor: PaletaAplicativo.fundo,
      body: Stack(
        children: [
          Column(
            children: [
              _buildCustomHeader(context),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 340),
                              child: AspectRatio(
                                aspectRatio: 2 / 3,
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.25),
                                        blurRadius: 15,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    borderRadius: BorderRadius.circular(16.0),
                                    clipBehavior: Clip.antiAlias,
                                    child: Semantics(
                                      key: const ValueKey('capa_para_jogar'),
                                      button: true,
                                      label: 'Preparar jogadores',
                                      child: InkWell(
                                        onTap: _iniciando ? null : iniciarJogo,
                                        child: Image.asset(
                                          'assets/capa-${widget.baralhoSelecionado}.png',
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                            return const Text(
                                              'Erro ao carregar capa',
                                              style:
                                                  TextStyle(color: Colors.red),
                                              textAlign: TextAlign.center,
                                            );
                                          },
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
                      Center(
                        key: const ValueKey('editar_baralho'),
                        child: _buildActionButton(
                          label: 'Editar baralho',
                          onPressed: goToCardSelection,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return TutorialPagina(
      pagina: 'baralho',
      dicas: const [
        (
          alvo: 'capa_para_jogar',
          titulo: 'Preparar a partida',
          texto: 'Toque na capa para escolher os jogadores e a ordem da roda.'
        ),
        (
          alvo: 'editar_baralho',
          titulo: 'Escolher o que entra no jogo',
          texto:
              'Use Editar baralho para incluir ou tirar cartas antes da partida.'
        ),
      ],
      child: pagina,
    );
  }

  Widget _buildActionButton(
      {required String label, required VoidCallback onPressed}) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: PaletaAplicativo.superficie,
        foregroundColor: PaletaAplicativo.texto,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
        elevation: 5,
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildCustomHeader(BuildContext context) {
    return ClipPath(
      clipper: WaveClipper(),
      child: Container(
        height: 150,
        color: PaletaAplicativo.cabecalho,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 40, 16, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: 'Voltar',
                icon:
                    const Icon(Icons.arrow_back, color: Colors.white, size: 30),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height - 50);
    var firstControlPoint = Offset(size.width / 4, size.height);
    var firstEndPoint = Offset(size.width / 2.2, size.height - 30.0);
    path.quadraticBezierTo(firstControlPoint.dx, firstControlPoint.dy,
        firstEndPoint.dx, firstEndPoint.dy);
    var secondControlPoint =
        Offset(size.width - (size.width / 3.25), size.height - 65);
    var secondEndPoint = Offset(size.width, size.height - 40);
    path.quadraticBezierTo(secondControlPoint.dx, secondControlPoint.dy,
        secondEndPoint.dx, secondEndPoint.dy);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
