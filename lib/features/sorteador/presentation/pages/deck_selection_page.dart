import 'package:bebaralho/core/theme/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:bebaralho/features/sorteador/controller/sorteador_provider.dart';
import 'package:bebaralho/features/sorteador/presentation/widgets/carta_widget.dart';

class DeckSelectionPage extends StatefulWidget {
  final String baralhoSelecionado;

  const DeckSelectionPage({super.key, required this.baralhoSelecionado});

  @override
  State<DeckSelectionPage> createState() => _DeckSelectionPageState();
}

class _DeckSelectionPageState extends State<DeckSelectionPage> {
  late final List<String> todasCartas;
  late final Set<String> cartasSelecionadas;

  @override
  void initState() {
    super.initState();
    final controller = context.read<SorteadorProvider>().controller;
    controller.trocarBaralho(widget.baralhoSelecionado);
    todasCartas = controller.obterTodasCartas();
    cartasSelecionadas = controller.cartasSelecionadas.toSet();
  }

  void alternarSelecaoCarta(String carta) {
    setState(() {
      if (!cartasSelecionadas.remove(carta)) cartasSelecionadas.add(carta);
    });
  }

  void salvarSelecaoCartas() {
    if (cartasSelecionadas.isEmpty) return;
    context.read<SorteadorProvider>().atualizarCartasSelecionadas(
          todasCartas.where(cartasSelecionadas.contains).toList(),
        );
    Navigator.pop(context);
  }

  void ampliarCarta(String carta) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
                child: InteractiveViewer(
                    child: CartaWidget(caminhoImagem: carta))),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fechar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PaletaAplicativo.fundo,
      appBar: AppBar(
        title: const Text('Escolher cartas'),
        backgroundColor: PaletaAplicativo.cabecalho,
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'Toque para remover ou incluir uma carta na partida. '
              'Segure para ampliar.',
              textAlign: TextAlign.center,
            ),
          ),
          Wrap(
            spacing: 16,
            children: [
              TextButton(
                onPressed: () =>
                    setState(() => cartasSelecionadas.addAll(todasCartas)),
                child: const Text('Incluir todas'),
              ),
              TextButton(
                onPressed: () => setState(cartasSelecionadas.clear),
                child: const Text('Remover todas'),
              ),
            ],
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.65,
              ),
              itemCount: todasCartas.length,
              itemBuilder: (context, indice) {
                final carta = todasCartas[indice];
                final incluida = cartasSelecionadas.contains(carta);
                return Semantics(
                  label: 'Carta ${indice + 1}',
                  selected: incluida,
                  button: true,
                  child: InkWell(
                    key: ValueKey('card-$indice'),
                    onTap: () => alternarSelecaoCarta(carta),
                    onLongPress: () => ampliarCarta(carta),
                    borderRadius: BorderRadius.circular(12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CartaWidget(caminhoImagem: carta, interativa: false),
                          if (!incluida)
                            ColoredBox(
                                color: Colors.white.withValues(alpha: 0.8)),
                          Positioned(
                            top: 6,
                            right: 6,
                            child: Icon(
                              incluida
                                  ? Icons.check_circle
                                  : Icons.remove_circle,
                              color: incluida
                                  ? PaletaAplicativo.destaque
                                  : Colors.red,
                            ),
                          ),
                          if (!incluida)
                            const Center(
                              child: Text(
                                'Fora da partida',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                  '${cartasSelecionadas.length} de ${todasCartas.length} cartas na partida'),
              if (cartasSelecionadas.isEmpty)
                const Text('Escolha pelo menos uma carta para continuar.'),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed:
                      cartasSelecionadas.isEmpty ? null : salvarSelecaoCartas,
                  child: const Text('Usar seleção'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
