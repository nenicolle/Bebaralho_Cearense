import 'package:bebaralho/core/theme/theme.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

class CartaWidget extends StatefulWidget {
  final String caminhoImagem;
  final bool interativa;
  final bool parallax;
  const CartaWidget(
      {super.key,
      required this.caminhoImagem,
      this.interativa = true,
      this.parallax = false});
  @override
  State<CartaWidget> createState() => _CartaWidgetState();
}

class _CartaWidgetState extends State<CartaWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _retorno =
      AnimationController.unbounded(vsync: this)
        ..addListener(() {
          if (mounted) {
            setState(() => _inclinacao = _inicioRetorno * (1 - _retorno.value));
          }
        });
  Offset _inclinacao = Offset.zero;
  Offset _inicioRetorno = Offset.zero;
  int? _ponteiro;

  void _soltar() {
    _ponteiro = null;
    if (_inclinacao.distance < 0.001) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() => _inclinacao = Offset.zero);
      return;
    }
    _inicioRetorno = _inclinacao;
    _retorno.animateWith(SpringSimulation(
      const SpringDescription(mass: 1, stiffness: 210, damping: 24),
      0,
      1,
      0,
    ));
  }

  @override
  void didUpdateWidget(CartaWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.caminhoImagem != widget.caminhoImagem) {
      _retorno.stop();
      _inclinacao = Offset.zero;
      _ponteiro = null;
    }
  }

  @override
  void dispose() {
    _retorno.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final imagem = Image.asset(widget.caminhoImagem,
        width: double.infinity, height: 600, fit: BoxFit.contain);
    if (!widget.interativa) return imagem;
    return LayoutBuilder(builder: (contexto, area) {
      void acompanhar(PointerEvent evento, {bool hover = false}) {
        if ((hover ? _ponteiro != null : _ponteiro != evento.pointer) ||
            MediaQuery.disableAnimationsOf(context)) {
          return;
        }
        final largura = area.maxWidth.isFinite ? area.maxWidth : 300.0;
        final altura = area.maxHeight.isFinite ? area.maxHeight : 600.0;
        final posicao = Offset(
          (evento.localPosition.dx / largura * 2 - 1).clamp(-1, 1),
          (evento.localPosition.dy / altura * 2 - 1).clamp(-1, 1),
        );
        _retorno.stop();
        setState(() => _inclinacao = posicao);
      }

      return MouseRegion(
        onHover: widget.parallax
            ? (evento) => acompanhar(evento, hover: true)
            : null,
        onExit: (_) {
          if (_ponteiro == null) _soltar();
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (evento) {
            if (_ponteiro != null) return;
            _retorno.stop();
            _ponteiro = evento.pointer;
            acompanhar(evento);
          },
          onPointerMove: (evento) => acompanhar(evento),
          onPointerUp: (evento) {
            if (_ponteiro == evento.pointer) _soltar();
          },
          onPointerCancel: (evento) {
            if (_ponteiro == evento.pointer) _soltar();
          },
          child: Transform(
            key: const ValueKey('perspectiva_carta'),
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0008)
              ..rotateX(-_inclinacao.dy * 0.10)
              ..rotateY(_inclinacao.dx * 0.10),
            child: RepaintBoundary(
                child: Stack(alignment: Alignment.center, children: [
              DecoratedBox(
                  decoration: BoxDecoration(boxShadow: [
                    BoxShadow(
                        color:
                            PaletaAplicativo.cabecalho.withValues(alpha: 0.10),
                        blurRadius: 20,
                        offset: Offset(
                            _inclinacao.dx * -6, 6 - _inclinacao.dy * 4)),
                  ]),
                  child: widget.parallax
                      ? Padding(
                          padding: const EdgeInsets.all(8),
                          child: Transform.translate(
                            key: const ValueKey('camada_parallax_carta'),
                            offset: _inclinacao * -8,
                            child: imagem,
                          ),
                        )
                      : imagem),
              if (_inclinacao.distance > 0.01)
                Positioned.fill(
                    child: IgnorePointer(
                  child: DecoratedBox(
                      decoration: BoxDecoration(
                          gradient: RadialGradient(
                    center: Alignment(_inclinacao.dx, _inclinacao.dy),
                    radius: 1.2,
                    colors: [
                      Colors.white.withValues(alpha: 0.09),
                      Colors.white.withValues(alpha: 0)
                    ],
                  ))),
                )),
            ])),
          ),
        ),
      );
    });
  }
}
