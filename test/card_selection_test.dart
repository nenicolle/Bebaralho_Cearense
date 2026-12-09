import 'package:bebaralho/features/sorteador/controller/sorteador_controller.dart';
import 'package:bebaralho/features/sorteador/controller/sorteador_provider.dart';
import 'package:bebaralho/features/sorteador/presentation/pages/deck_start_page.dart';
import 'package:bebaralho/features/sorteador/presentation/pages/sorteador_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bebaralho/features/sorteador/provider/carta_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(CartaProvider.carregarCartas);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('Reabrir o mesmo baralho preserva as cartas escolhidas', () {
    final controller = SorteadorController();
    controller.atualizarCartasSelecionadas(['assets/bebaralho-cearense/2.jpg']);
    controller.trocarBaralho('bebaralho-cearense');

    expect(controller.cartaAtual, 'assets/bebaralho-cearense/2.jpg');
    controller.proximaCarta();
    expect(controller.jogoFinalizado, isTrue);
  });

  test('Uma seleção vazia não restaura silenciosamente as cartas removidas',
      () {
    final controller = SorteadorController();
    controller.atualizarCartasSelecionadas(['assets/bebaralho-cearense/2.jpg']);
    expect(
        () => controller.atualizarCartasSelecionadas([]), throwsArgumentError);
    expect(controller.cartaAtual, 'assets/bebaralho-cearense/2.jpg');
  });

  testWidgets('Não confirma sem cartas e permite reincluir uma carta',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = SorteadorProvider();
    addTearDown(provider.dispose);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: const MaterialApp(
        home: DeckStartPage(baralhoSelecionado: 'bebaralho-br'),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('76 de 76 cartas na partida'), findsNothing);
    expect(tester.takeException(), isNull);
    final editar = find.text('Editar baralho');
    expect(tester.getCenter(editar).dx, 200);
    expect(find.text('COMEÇAR'), findsNothing);
    await tester.tap(editar);
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('card-0')));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remover todas'));
    await tester.pump();
    expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithText(ElevatedButton, 'Usar seleção'),
            )
            .onPressed,
        isNull);
    expect(provider.controller.cartasSelecionadas, hasLength(76));

    await tester.tap(find.byKey(const ValueKey('card-0')));
    await tester.pump();
    await tester.tap(find.text('Usar seleção'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Preparar jogadores'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fazer nossa própria regra'));
    await tester.pumpAndSettle();
    expect(provider.cartaAtual, 'assets/bebaralho-br/1.png');
    provider.proximaCarta();
    expect(provider.controller.jogoFinalizado, isTrue);
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Excluir, confirmar, revisar e começar mantém a seleção',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = SorteadorProvider();
    addTearDown(provider.dispose);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: const MaterialApp(
        home: DeckStartPage(baralhoSelecionado: 'bebaralho-cearense'),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Editar baralho'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('card-0')));
    await tester.pump();
    expect(find.text('97 de 98 cartas na partida'), findsOneWidget);
    await tester.tap(find.text('Usar seleção'));
    await tester.pumpAndSettle();
    expect(provider.controller.cartasSelecionadas, hasLength(97));
    expect(provider.controller.cartasSelecionadas,
        isNot(contains('assets/bebaralho-cearense/1.jpg')));
    expect(provider.controller.cartasSelecionadas,
        contains('assets/bebaralho-cearense/98.jpg'));

    await tester.tap(find.text('Editar baralho'));
    await tester.pumpAndSettle();
    expect(find.text('97 de 98 cartas na partida'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('card-1')));
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(provider.controller.cartasSelecionadas, hasLength(97));

    await tester.tap(find.bySemanticsLabel('Preparar jogadores'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fazer nossa própria regra'));
    await tester.pumpAndSettle();
    expect(find.byType(SorteadorPage), findsOneWidget);
    final seen = <String>{};
    for (var i = 0; i < 97; i++) {
      expect(provider.controller.cartaAtual,
          isNot('assets/bebaralho-cearense/1.jpg'));
      expect(seen.add(provider.controller.cartaAtual), isTrue);
      provider.controller.proximaCarta();
    }
    expect(provider.controller.jogoFinalizado, isTrue);
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
