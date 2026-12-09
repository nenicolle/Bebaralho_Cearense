import 'dart:math' as math;

import 'package:bebaralho/core/theme/theme.dart';
import 'package:bebaralho/core/tutorial_pagina.dart';
import 'package:material_ui/material_ui.dart';
import 'package:bebaralho/features/sorteador/presentation/pages/deck_start_page.dart';
import 'ferramenta_baralho_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _baralhos = [
    (id: 'hipoteticamente', titulo: 'Hipoteticamente'),
    (id: 'bebaralho-cearense', titulo: 'Bebaralho Cearense'),
    (id: 'bebaralho-br', titulo: 'Bebaralho BR'),
  ];

  int _destaque = 1;
  double _arrasto = 0;

  @override
  Widget build(BuildContext context) {
    final pagina = Scaffold(
      backgroundColor: PaletaAplicativo.fundo,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
              child: LayoutBuilder(builder: (context, area) {
                final alturaMenu = (area.maxHeight * 0.18).clamp(72.0, 154.0);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _buildDeckSection(context)),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: alturaMenu,
                      child: Row(children: [
                        Expanded(
                          child: _buildMenuCard(context,
                              titulo: 'Criar', icone: Icons.add_box_rounded),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildMenuCard(context,
                              titulo: 'Mixar', icone: Icons.layers_rounded),
                        ),
                      ]),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ),
    );
    return TutorialPagina(
      pagina: 'inicio',
      dicas: const [
        (
          alvo: 'capas_baralhos',
          titulo: 'Baralhos disponíveis',
          texto: 'Deslize para girar os baralhos e toque numa capa para abrir.'
        ),
        (
          alvo: 'menu_criar',
          titulo: 'Criar um baralho',
          texto:
              'Este é o espaço para criar um baralho do zero, com suas fotos e textos. A criação ainda está em desenvolvimento.'
        ),
        (
          alvo: 'menu_mixar',
          titulo: 'Misturar baralhos',
          texto:
              'Combine cartas dos baralhos que já existem para jogar com a sua mistura.'
        ),
      ],
      child: pagina,
    );
  }

  Widget _buildDeckSection(BuildContext context) {
    return LayoutBuilder(builder: (context, area) {
      final largura = math.min(area.maxWidth, area.maxHeight / 1.4);
      final duracao = MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 280);
      return Center(
        child: SizedBox(
          key: const ValueKey('capas_baralhos'),
          width: largura,
          height: largura * 1.4,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (_) => _arrasto = 0,
            onHorizontalDragUpdate: (detalhes) => _arrasto += detalhes.delta.dx,
            onHorizontalDragEnd: (detalhes) {
              final velocidade = detalhes.primaryVelocity ?? 0;
              final direcao = _arrasto.abs() >= 32 ? _arrasto : velocidade;
              if (_arrasto.abs() < 32 && velocidade.abs() < 450) return;
              setState(() {
                _destaque =
                    (_destaque + (direcao < 0 ? 1 : -1)) % _baralhos.length;
              });
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (final posicao in [-1, 1, 0])
                  _posicionarBaralho(context, largura, posicao, duracao),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _posicionarBaralho(
      BuildContext context, double largura, int posicao, Duration duracao) {
    final baralho = _baralhos[(_destaque + posicao) % _baralhos.length];
    final frente = posicao == 0;
    final margem = frente ? 0.225 : (posicao < 0 ? 0.02 : 0.54);
    return AnimatedPositioned(
      key: ValueKey(baralho.id),
      duration: duracao,
      curve: Curves.easeInOutCubic,
      left: largura * margem,
      top: frente ? largura * 0.45 : 0,
      width: largura * (frente ? 0.55 : 0.44),
      height: largura * (frente ? 0.95 : 0.79),
      child: _buildDeckCard(context,
          baralho: baralho.id, titulo: baralho.titulo, destaque: frente),
    );
  }

  Widget _buildMenuCard(BuildContext context,
      {required String titulo, required IconData icone}) {
    final cantos = BorderRadius.circular(40);
    return DecoratedBox(
      key: ValueKey('menu_${titulo.toLowerCase()}'),
      decoration: BoxDecoration(
        borderRadius: cantos,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: Material(
        color: const Color(0xFFE2E5E7),
        borderRadius: cantos,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => FerramentaBaralhoPage(titulo: titulo))),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(icone, color: PaletaAplicativo.destaque, size: 56),
                  const SizedBox(height: 16),
                  Text(titulo,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.black,
                          fontSize: 18,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeckCard(BuildContext context,
      {required String baralho,
      required String titulo,
      bool destaque = false}) {
    return Semantics(
      button: true,
      label: titulo,
      child: GestureDetector(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => DeckStartPage(baralhoSelecionado: baralho),
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            color: PaletaAplicativo.cabecalho,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: destaque ? 0.32 : 0.16),
                blurRadius: destaque ? 18 : 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              'assets/capa-$baralho.png',
              excludeFromSemantics: true,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return const Text(
                  'Erro ao carregar',
                  style: TextStyle(color: Colors.red),
                  textAlign: TextAlign.center,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
