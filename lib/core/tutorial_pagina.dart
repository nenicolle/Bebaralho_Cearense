import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme/theme.dart';

class TutoriaisAtivos extends InheritedWidget {
  const TutoriaisAtivos({super.key, required super.child});

  @override
  bool updateShouldNotify(TutoriaisAtivos oldWidget) => false;
}

typedef DicaTutorial = ({String alvo, String titulo, String texto});

class TutorialPagina extends StatefulWidget {
  const TutorialPagina({
    super.key,
    required this.pagina,
    required this.dicas,
    required this.child,
    this.pronto = true,
    this.aoFinalizar,
  });

  final String pagina;
  final List<DicaTutorial> dicas;
  final Widget child;
  final bool pronto;
  final VoidCallback? aoFinalizar;

  @override
  State<TutorialPagina> createState() => _TutorialPaginaState();
}

class _TutorialPaginaState extends State<TutorialPagina> {
  bool _agendado = false;

  Element? _localizar(String alvo) {
    final chave = ValueKey(alvo);
    Element? encontrado;
    void buscar(Element elemento) {
      if (encontrado != null) return;
      if (elemento.widget.key == chave) {
        encontrado = elemento;
      } else {
        elemento.visitChildren(buscar);
      }
    }

    context.visitChildElements(buscar);
    return encontrado;
  }

  Future<void> _exibir() async {
    final chave = 'tutorial_pagina_${widget.pagina}';
    try {
      final preferencias = await SharedPreferences.getInstance();
      if (!mounted || preferencias.getBool(chave) == true) return;
      final rota = ModalRoute.of(context);
      while (mounted && rota?.animation?.isAnimating == true) {
        await WidgetsBinding.instance.endOfFrame;
      }
      if (!mounted || rota?.isCurrent != true) return;

      var iniciou = false;
      for (final dica in widget.dicas) {
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
        final alvo = _localizar(dica.alvo);
        if (alvo == null) continue;
        await Scrollable.ensureVisible(alvo, alignment: 0.5);
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted || !alvo.mounted) return;
        final caixa = alvo.findRenderObject();
        final overlay =
            Overlay.of(context, rootOverlay: true).context.findRenderObject();
        if (caixa is! RenderBox || overlay is! RenderBox || !caixa.hasSize) {
          continue;
        }
        final area = MatrixUtils.transformRect(
          caixa.getTransformTo(overlay),
          Offset.zero & caixa.size,
        ).intersect(Offset.zero & overlay.size);
        if (area.isEmpty) continue;
        if (!iniciou) {
          iniciou = await preferencias.setBool(chave, true);
          if (!mounted || !iniciou) return;
        }
        final proxima = await showGeneralDialog<bool>(
          context: context,
          barrierColor: Colors.transparent,
          transitionDuration: Duration.zero,
          pageBuilder: (context, _, __) => _DicaSobreposta(
            area: area,
            dica: dica,
          ),
        );
        if (proxima != true) return;
      }
    } catch (erro) {
      debugPrint('Não foi possível exibir as dicas de ${widget.pagina}: $erro');
    } finally {
      if (mounted) widget.aoFinalizar?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_agendado &&
        widget.pronto &&
        context.dependOnInheritedWidgetOfExactType<TutoriaisAtivos>() != null) {
      _agendado = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _exibir();
      });
    }
    return widget.child;
  }
}

class _DicaSobreposta extends StatelessWidget {
  const _DicaSobreposta({required this.area, required this.dica});

  final Rect area;
  final DicaTutorial dica;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: _Destaque(area.inflate(5))),
        CustomSingleChildLayout(
          delegate: _PosicaoDica(area, MediaQuery.paddingOf(context)),
          child: Material(
            key: const ValueKey('popover_tutorial'),
            elevation: 8,
            color: PaletaAplicativo.branco,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 8, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(dica.titulo,
                            style: const TextStyle(
                              color: PaletaAplicativo.destaque,
                              fontWeight: FontWeight.bold,
                            )),
                      ),
                      IconButton(
                        tooltip: 'Fechar dica',
                        onPressed: () => Navigator.pop(context, true),
                        icon: const Icon(Icons.close, size: 20),
                      ),
                    ],
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(dica.texto),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Destaque extends CustomPainter {
  const _Destaque(this.area);

  final Rect area;

  @override
  void paint(Canvas canvas, Size size) {
    final contorno = RRect.fromRectAndRadius(area, const Radius.circular(14));
    final mascara = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(contorno);
    canvas.drawPath(mascara, Paint()..color = Colors.black54);
    canvas.drawRRect(
      contorno,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_Destaque oldDelegate) => oldDelegate.area != area;
}

class _PosicaoDica extends SingleChildLayoutDelegate {
  const _PosicaoDica(this.area, this.margens);

  final Rect area;
  final EdgeInsets margens;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final largura = (constraints.maxWidth - 32).clamp(0.0, 300.0);
    return BoxConstraints(
      minWidth: largura,
      maxWidth: largura,
      maxHeight:
          (constraints.maxHeight - margens.vertical - 24).clamp(0.0, 260.0),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    const espaco = 14.0;
    final topo = margens.top + 10;
    final limite = size.height - margens.bottom - childSize.height - 10;
    final acima = area.top - childSize.height - espaco;
    final abaixo = area.bottom + espaco;
    final y = abaixo <= limite ? abaixo : acima;
    return Offset(
      (area.center.dx - childSize.width / 2).clamp(
          16.0, (size.width - childSize.width - 16).clamp(16.0, size.width)),
      y.clamp(topo, limite < topo ? topo : limite),
    );
  }

  @override
  bool shouldRelayout(_PosicaoDica oldDelegate) =>
      area != oldDelegate.area || margens != oldDelegate.margens;
}
