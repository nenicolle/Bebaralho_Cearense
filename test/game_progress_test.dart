import 'package:bebaralho/features/sorteador/controller/sorteador_controller.dart';
import 'package:bebaralho/features/sorteador/controller/sorteador_provider.dart';
import 'package:bebaralho/features/sorteador/presentation/pages/sorteador_page.dart';
import 'package:bebaralho/features/sorteador/presentation/widgets/carta_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:bebaralho/features/sorteador/provider/carta_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(CartaProvider.carregarCartas);
  for (final baralho in [
    'bebaralho-br',
    'bebaralho-cearense',
    'hipoteticamente'
  ]) {
    testWidgets('Parallax acompanha o toque nas cartas de $baralho',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final provider = SorteadorProvider()..trocarBaralho(baralho);
      addTearDown(provider.dispose);
      await tester.pumpWidget(ChangeNotifierProvider.value(
          value: provider, child: const MaterialApp(home: SorteadorPage())));
      await tester.pumpAndSettle();
      final camada = find.byKey(const ValueKey('camada_parallax_carta'));
      expect(camada, findsOneWidget);
      final gesto =
          await tester.startGesture(tester.getCenter(find.byType(CartaWidget)));
      await gesto.moveBy(const Offset(0, 55));
      await tester.pump();
      expect(tester.widget<Transform>(camada).transform.entry(1, 3).abs(),
          greaterThan(0));
      await gesto.up();
      await tester.pumpAndSettle();
      expect(tester.widget<Transform>(camada).transform.entry(1, 3),
          closeTo(0, 0.01));
      provider.proximaCarta();
      await tester.pumpAndSettle();
      expect(camada, findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  testWidgets('Carta acompanha o dedo, retorna e avança com arraste longo',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = SorteadorProvider();
    addTearDown(provider.dispose);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: const MaterialApp(home: SorteadorPage()),
    ));
    await tester.pumpAndSettle();
    final card = find.byType(CartaWidget);
    final origin = tester.getCenter(card);
    final shortDrag = await tester.startGesture(origin);
    await shortDrag.moveBy(const Offset(-25, 0));
    await shortDrag.moveBy(const Offset(-30, 0));
    await tester.pump();
    expect(tester.getCenter(card).dx, lessThan(origin.dx - 20));
    expect(provider.controller.cartaAtualIndex, 0);
    await tester.pump(const Duration(milliseconds: 200));
    await shortDrag.up();
    await tester.pumpAndSettle();
    expect(tester.getCenter(card).dx, closeTo(origin.dx, 0.1));
    expect(provider.controller.cartaAtualIndex, 0);

    final cancelled = await tester.startGesture(origin);
    await cancelled.moveBy(const Offset(-30, 0));
    await cancelled.moveBy(const Offset(-30, 0));
    await tester.pump();
    await cancelled.cancel();
    await tester.pumpAndSettle();
    expect(tester.getCenter(card).dx, closeTo(origin.dx, 0.1));
    expect(provider.controller.cartaAtualIndex, 0);

    final longDrag = await tester.startGesture(origin);
    await longDrag.moveBy(const Offset(-25, 0));
    await longDrag.moveBy(const Offset(-140, 0));
    await tester.pump();
    expect(tester.getCenter(card).dx, lessThan(origin.dx - 100));
    await tester.pump(const Duration(milliseconds: 200));
    await longDrag.up();
    await tester.pumpAndSettle();
    expect(provider.controller.cartaAtualIndex, 1);
    expect(tester.getCenter(card).dx, closeTo(origin.dx, 0.1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('A carta desliza e arrastos consecutivos não pulam cartas',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = SorteadorProvider();
    addTearDown(provider.dispose);
    provider.atualizarCartasSelecionadas([
      'assets/bebaralho-cearense/1.jpg',
      'assets/bebaralho-cearense/2.jpg',
      'assets/bebaralho-cearense/3.jpg',
    ]);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: const MaterialApp(home: SorteadorPage()),
    ));
    await tester.pumpAndSettle();
    final initialX = tester.getTopLeft(find.byType(CartaWidget)).dx;
    await tester.flingFrom(const Offset(200, 400), const Offset(-240, 0), 1000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getTopLeft(find.byType(CartaWidget)).dx, lessThan(initialX));
    expect(provider.controller.cartaAtualIndex, 0);
    await tester.flingFrom(const Offset(200, 400), const Offset(-240, 0), 1000);
    await tester.pumpAndSettle();
    expect(provider.controller.cartaAtualIndex, 1);
    expect(
        tester.getTopLeft(find.byType(CartaWidget)).dx, closeTo(initialX, 0.1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('Sorteia cada carta uma vez e não reinicia ao esgotar o baralho', () {
    final controller = SorteadorController();
    controller.atualizarCartasSelecionadas([
      'assets/bebaralho-cearense/1.jpg',
      'assets/bebaralho-cearense/2.jpg',
      'assets/bebaralho-cearense/3.jpg',
    ]);
    final seen = <String>{};
    for (var i = 0; i < 3; i++) {
      expect(seen.add(controller.cartaAtual), isTrue);
      controller.proximaCarta();
    }
    expect(seen, hasLength(3));
    for (var i = 0; i < 5; i++) {
      expect(controller.cartaAtual, isEmpty);
      controller.proximaCarta();
    }
  });

  testWidgets('Carta maior, histórico ao voltar e nova partida explícita',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = SorteadorProvider();
    addTearDown(provider.dispose);
    provider.atualizarCartasSelecionadas([
      'assets/bebaralho-cearense/1.jpg',
      'assets/bebaralho-cearense/2.jpg',
    ]);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: const MaterialApp(home: SorteadorPage()),
    ));
    await tester.pumpAndSettle();
    final cardSize = tester.getSize(find.byType(CartaWidget));
    expect(cardSize.width, greaterThan(260));
    expect(cardSize.height, greaterThan(390));
    final imagens = provider.controller.cartasEmbaralhadas;
    final bordaDireita = find.image(AssetImage(imagens[1]));
    expect(tester.getSize(bordaDireita).width, 12);
    expect(tester.getTopRight(bordaDireita).dx, 400);
    final first = provider.cartaAtual;
    await tester.flingFrom(const Offset(200, 400), const Offset(-240, 0), 1000);
    await tester.pumpAndSettle();
    expect(provider.cartaAtual, isNot(first));
    final bordaEsquerda = find.image(AssetImage(first));
    expect(tester.getSize(bordaEsquerda).width, 12);
    expect(tester.getTopLeft(bordaEsquerda).dx, 0);
    final second = provider.cartaAtual;
    await tester.fling(find.byType(CartaWidget), const Offset(200, 0), 1000);
    await tester.pumpAndSettle();
    expect(provider.cartaAtual, first);
    expect(provider.emHistorico, isTrue);
    await tester.flingFrom(const Offset(200, 400), const Offset(-240, 0), 1000);
    await tester.pumpAndSettle();
    expect(provider.cartaAtual, second);
    await tester.flingFrom(const Offset(200, 400), const Offset(-240, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.byType(CartaWidget), findsNothing);
    expect(find.text('Todas as cartas foram jogadas'), findsOneWidget);
    await tester.tap(find.text('Nova partida'));
    await tester.pumpAndSettle();
    expect(find.byType(CartaWidget), findsOneWidget);
    expect(find.text('Carta 1 de 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
