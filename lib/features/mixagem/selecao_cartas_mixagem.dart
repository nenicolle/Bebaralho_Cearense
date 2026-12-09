import 'package:material_ui/material_ui.dart';
import '../../core/theme/theme.dart';
import '../../core/tutorial_pagina.dart';
import 'mixagem_controller.dart';

/// Rascunho local: somente o botão de confirmação altera a mistura.
class SelecaoCartasMixagem extends StatefulWidget {
  final SelecaoBaralho baralho;
  final ValueChanged<Set<String>> onConfirmar;
  const SelecaoCartasMixagem(
      {super.key, required this.baralho, required this.onConfirmar});

  @override
  State<SelecaoCartasMixagem> createState() => _SelecaoCartasMixagemState();
}

class _SelecaoCartasMixagemState extends State<SelecaoCartasMixagem> {
  late final Set<String> _selecionadas = widget.baralho.rascunhoInicial;
  bool _somenteSelecionadas = false;

  @override
  Widget build(BuildContext context) {
    final baralho = widget.baralho;
    final cartas = baralho.cartas
        .where((c) => !_somenteSelecionadas || _selecionadas.contains(c.id))
        .toList();
    final pagina = Column(children: [
      Expanded(
          child: CustomScrollView(slivers: [
        SliverToBoxAdapter(
            child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(children: [
            ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(baralho.capa,
                    width: 40,
                    height: 60,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox(
                            width: 40,
                            height: 60,
                            child: Icon(Icons.image_not_supported_outlined)))),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(baralho.nome,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                      '${_selecionadas.length} de ${baralho.cartas.length} cartas selecionadas'),
                ])),
          ]),
        )),
        SliverToBoxAdapter(
            child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(spacing: 8, children: [
            ChoiceChip(
                label: Text('Todas (${baralho.cartas.length})'),
                selected: !_somenteSelecionadas,
                onSelected: (_) =>
                    setState(() => _somenteSelecionadas = false)),
            ChoiceChip(
                label: Text('Selecionadas (${_selecionadas.length})'),
                selected: _somenteSelecionadas,
                onSelected: (_) => setState(() => _somenteSelecionadas = true)),
          ]),
        )),
        if (cartas.isEmpty)
          const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: Text('Nenhuma carta selecionada.')))
        else
          SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 2 / 3),
                delegate: SliverChildBuilderDelegate((context, index) {
                  final carta = cartas[index];
                  final selecionada = _selecionadas.contains(carta.id);
                  return Semantics(
                      label: '${carta.id}: ${carta.nome}',
                      selected: selecionada,
                      button: true,
                      child: InkWell(
                        key: ValueKey('mix-carta-${carta.id}'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() {
                          if (!_selecionadas.remove(carta.id)) {
                            _selecionadas.add(carta.id);
                          }
                        }),
                        child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Stack(fit: StackFit.expand, children: [
                              Image.asset(carta.imagem,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Center(
                                          child: Icon(Icons
                                              .image_not_supported_outlined))),
                              Positioned(
                                  top: 6,
                                  right: 6,
                                  child: Container(
                                      width: 22,
                                      height: 22,
                                      decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: selecionada
                                              ? PaletaAplicativo.destaque
                                              : PaletaAplicativo.branco,
                                          border: Border.all(
                                              color:
                                                  PaletaAplicativo.destaque)),
                                      child: selecionada
                                          ? const Icon(Icons.check,
                                              color: Colors.white, size: 16)
                                          : null)),
                            ])),
                      ));
                }, childCount: cartas.length),
              )),
      ])),
      Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                  key: const ValueKey('confirmar_cartas_da_mistura'),
                  onPressed: () => widget.onConfirmar(Set.of(_selecionadas)),
                  child: const Text('Confirmar seleção')))),
    ]);
    return TutorialPagina(
      pagina: 'cartas_da_mistura',
      dicas: const [
        (
          alvo: 'confirmar_cartas_da_mistura',
          titulo: 'Personalize a mistura',
          texto:
              'Toque nas cartas para incluir ou tirar da mistura. Depois confirme para voltar à lista de baralhos.',
        ),
      ],
      child: pagina,
    );
  }
}
