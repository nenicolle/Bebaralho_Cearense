import 'package:bebaralho/features/home/home_page.dart';
import 'package:bebaralho/features/sorteador/controller/sorteador_provider.dart';
import 'package:bebaralho/features/sorteador/presentation/pages/deck_start_page.dart';
import 'package:bebaralho/features/sorteador/provider/carta_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(CartaProvider.carregarCartas);

  testWidgets('Deslizar gira os baralhos e tocar abre o baralho em destaque',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = SorteadorProvider();
    addTearDown(provider.dispose);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: const MaterialApp(home: HomePage()),
    ));
    await tester.pumpAndSettle();

    final centro =
        tester.getCenter(find.bySemanticsLabel('Bebaralho Cearense'));
    for (final titulo in [
      'Bebaralho BR',
      'Hipoteticamente',
      'Bebaralho Cearense'
    ]) {
      await tester.dragFrom(centro, const Offset(-110, 0));
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.bySemanticsLabel(titulo)), centro);
      expect(find.byType(DeckStartPage), findsNothing);
    }

    await tester.flingFrom(centro, const Offset(115, 0), 800);
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.bySemanticsLabel('Hipoteticamente')), centro);
    await tester.tapAt(centro);
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<DeckStartPage>(find.byType(DeckStartPage))
            .baralhoSelecionado,
        'hipoteticamente');
  });

  testWidgets('Criar e Mixar ficam lado a lado e abrem telas com seus títulos',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    await tester.pumpAndSettle();
    expect(find.text('jogadores'), findsNothing);
    expect(find.byTooltip('Rever abertura'), findsNothing);
    final cearense =
        tester.getRect(find.bySemanticsLabel('Bebaralho Cearense'));
    final hipoteticamente =
        tester.getRect(find.bySemanticsLabel('Hipoteticamente'));
    final br = tester.getRect(find.bySemanticsLabel('Bebaralho BR'));
    expect(cearense.center.dx, 180);
    expect(cearense.width, greaterThan(hipoteticamente.width));
    expect(cearense.overlaps(hipoteticamente), isTrue);
    expect(cearense.overlaps(br), isTrue);
    final criar = find.byKey(const ValueKey('menu_criar'));
    final mixar = find.byKey(const ValueKey('menu_mixar'));
    expect(criar, findsOneWidget);
    expect(mixar, findsOneWidget);
    expect(tester.getSize(criar), tester.getSize(mixar));
    expect(tester.getTopLeft(mixar).dx - tester.getTopRight(criar).dx, 16);
    expect(tester.getBottomLeft(criar).dy, 616);
    expect(tester.getTopLeft(criar).dy, tester.getTopLeft(mixar).dy);
    for (final titulo in ['Criar', 'Mixar']) {
      final botao = find.byKey(ValueKey('menu_${titulo.toLowerCase()}'));
      await tester.ensureVisible(botao);
      await tester.tap(botao);
      await tester.pumpAndSettle();
      expect(
          find.descendant(of: find.byType(AppBar), matching: find.text(titulo)),
          findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });
}
