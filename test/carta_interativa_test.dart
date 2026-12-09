import 'package:bebaralho/features/sorteador/presentation/widgets/carta_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'Carta inclina com toque, mantém imagem inteira e volta após soltar',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: Center(
      child: SizedBox(
          width: 240,
          height: 400,
          child: CartaWidget(caminhoImagem: 'assets/bebaralho-br/42.png')),
    ))));
    await tester.pumpAndSettle();
    final imagem = tester.widget<Image>(find.byType(Image));
    expect(imagem.fit, BoxFit.contain);
    final gesto =
        await tester.startGesture(tester.getCenter(find.byType(CartaWidget)));
    await gesto.moveBy(const Offset(45, 60));
    await tester.pump();
    final transformacao = tester
        .widget<Transform>(find.byKey(const ValueKey('perspectiva_carta')));
    expect(transformacao.transform.entry(3, 2), isNot(0));
    expect(transformacao.transform.entry(0, 2).abs(), greaterThan(0.01));
    await gesto.up();
    await tester.pumpAndSettle();
    final retorno = tester
        .widget<Transform>(find.byKey(const ValueKey('perspectiva_carta')));
    expect(retorno.transform.entry(0, 2), closeTo(0, 0.001));
    expect(retorno.transform.entry(1, 2), closeTo(0, 0.001));
    expect(tester.takeException(), isNull);
  });
}
