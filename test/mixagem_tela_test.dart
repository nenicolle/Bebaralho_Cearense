import 'package:bebaralho/features/home/ferramenta_baralho_page.dart';
import 'package:bebaralho/features/sorteador/controller/sorteador_provider.dart';
import 'package:bebaralho/features/sorteador/presentation/pages/player_selection.dart';
import 'package:bebaralho/features/sorteador/presentation/pages/sorteador_page.dart';
import 'package:bebaralho/features/sorteador/provider/carta_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(CartaProvider.carregarCartas);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<SorteadorProvider> abrir(WidgetTester tester,
      {double escala = 1, Size tamanho = const Size(360, 640)}) async {
    await tester.binding.setSurfaceSize(tamanho);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final fonte = SorteadorProvider();
    addTearDown(fonte.dispose);
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: fonte,
        child: MaterialApp(
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(escala)),
                child: child!),
            home: const FerramentaBaralhoPage(titulo: 'Mixar'))));
    await tester.pumpAndSettle();
    return fonte;
  }

  testWidgets(
      'Personalização confirma somente IDs escolhidos e voltar descarta rascunho',
      (tester) async {
    final fonte = await abrir(tester);
    expect(find.text('Mixar'), findsOneWidget);
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'Misturar tudo'))
            .onPressed,
        isNull);
    await tester
        .tap(find.byKey(const ValueKey('mix-personalizar-bebaralho-cearense')));
    await tester.pumpAndSettle();
    expect(find.text('0 de 98 cartas selecionadas'), findsOneWidget);
    expect(
        tester.widget<SliverGrid>(find.byType(SliverGrid)).gridDelegate,
        isA<SliverGridDelegateWithFixedCrossAxisCount>()
            .having((d) => d.crossAxisCount, 'colunas', 3));
    await tester.tap(find.byKey(const ValueKey('mix-carta-CE01')));
    await tester.pump();
    await tester.tap(find.text('Selecionadas (1)'));
    await tester.pump();
    expect(find.byKey(const ValueKey('mix-carta-CE01')), findsOneWidget);
    await tester.tap(find.text('Todas (98)'));
    await tester.pump();
    await tester.tap(find.text('Confirmar seleção'));
    await tester.pumpAndSettle();
    expect(find.text('1 baralho selecionado | 1 carta'), findsOneWidget);
    await tester
        .tap(find.byKey(const ValueKey('mix-personalizar-bebaralho-cearense')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mix-carta-CE02')));
    await tester.pump();
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('1 baralho selecionado | 1 carta'), findsOneWidget);
    await tester.tap(find.text('Misturar tudo'));
    await tester.pumpAndSettle();
    expect(find.byType(PlayerSelectionPage), findsOneWidget);
    expect(fonte.controller.baralhoAtual, 'bebaralho-cearense');
    await tester.tap(find.text('Fazer nossa própria regra'));
    await tester.pumpAndSettle();
    expect(find.byType(SorteadorPage), findsOneWidget);
    expect(fonte.controller.idsSelecionados, ['CE01']);
    expect(fonte.partida, isNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'Completo substitui parcial, checkbox retém seleção e vazio remove baralho',
      (tester) async {
    await abrir(tester);
    await tester
        .tap(find.byKey(const ValueKey('mix-personalizar-bebaralho-cearense')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mix-carta-CE01')));
    await tester.pump();
    await tester.tap(find.text('Confirmar seleção'));
    await tester.pumpAndSettle();
    await tester
        .tap(find.byKey(const ValueKey('mix-check-bebaralho-cearense')));
    await tester.pump();
    expect(find.text('0 baralhos selecionados | 0 cartas'), findsOneWidget);
    await tester
        .tap(find.byKey(const ValueKey('mix-check-bebaralho-cearense')));
    await tester.pump();
    expect(find.text('1 baralho selecionado | 1 carta'), findsOneWidget);
    await tester
        .tap(find.byKey(const ValueKey('mix-completo-bebaralho-cearense')));
    await tester.pump();
    expect(find.text('1 baralho selecionado | 98 cartas'), findsOneWidget);
    await tester
        .tap(find.byKey(const ValueKey('mix-personalizar-bebaralho-cearense')));
    await tester.pumpAndSettle();
    expect(find.text('98 de 98 cartas selecionadas'), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    // Outro baralho começa com rascunho vazio; confirmar não o inclui.
    final outro = find.byKey(const ValueKey('mix-personalizar-bebaralho-br'));
    await tester.scrollUntilVisible(outro, 100,
        scrollable: find.descendant(
            of: find.byType(ListView), matching: find.byType(Scrollable)));
    await tester.pumpAndSettle();
    await tester.tap(outro);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selecionadas (0)'));
    await tester.pump();
    expect(find.text('Nenhuma carta selecionada.'), findsOneWidget);
    await tester.tap(find.text('Confirmar seleção'));
    await tester.pumpAndSettle();
    expect(find.text('1 baralho selecionado | 98 cartas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mistura com HI exige roda e cancelar início não muda partida',
      (tester) async {
    final fonte = await abrir(tester, escala: 1.3);
    final hi = find.byKey(const ValueKey('mix-completo-hipoteticamente'));
    await tester.ensureVisible(hi);
    await tester.pumpAndSettle();
    await tester.tap(hi);
    await tester.pump();
    expect(find.text('11 desafios sem coins'), findsOneWidget);
    expect(find.text('1 baralho selecionado | 11 cartas'), findsOneWidget);
    final idsAntes = fonte.controller.idsSelecionados;
    await tester.tap(find.text('Misturar tudo'));
    await tester.pumpAndSettle();
    expect(find.byType(PlayerSelectionPage), findsOneWidget);
    expect(find.text('Fazer nossa própria regra'), findsNothing);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(fonte.controller.idsSelecionados, idsAntes);
    expect(find.byType(FerramentaBaralhoPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Editor cabe com fonte ampliada e controles têm rótulos acessíveis',
      (tester) async {
    await abrir(tester, escala: 2, tamanho: const Size(320, 480));
    expect(
        tester
            .widget<Checkbox>(
                find.byKey(const ValueKey('mix-check-bebaralho-cearense')))
            .semanticLabel,
        'Incluir Bebaralho Cearense na mistura');
    final personalizar =
        find.byKey(const ValueKey('mix-personalizar-bebaralho-cearense'));
    await Scrollable.ensureVisible(tester.element(personalizar),
        alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(personalizar);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final primeira = find.byKey(const ValueKey('mix-carta-CE01'));
    await tester.scrollUntilVisible(primeira, 100,
        scrollable: find.descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable)));
    await tester.pumpAndSettle();
    await tester.tap(primeira);
    await tester.pump();
    await tester.tap(find.text('Confirmar seleção'));
    await tester.pumpAndSettle();
    expect(find.text('1 baralho selecionado | 1 carta'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
