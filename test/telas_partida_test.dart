import 'package:bebaralho/features/sorteador/controller/sorteador_provider.dart';
import 'package:bebaralho/features/sorteador/presentation/pages/deck_start_page.dart';
import 'package:bebaralho/features/sorteador/presentation/pages/player_selection.dart';
import 'package:bebaralho/features/sorteador/presentation/pages/sorteador_page.dart';
import 'package:bebaralho/features/sorteador/provider/carta_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bebaralho/features/sorteador/controller/partida_controller.dart';
import 'package:bebaralho/models/partida_model.dart';
import 'package:bebaralho/models/player_model.dart';
import 'package:bebaralho/features/sorteador/presentation/widgets/carta_widget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(CartaProvider.carregarCartas);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Decisão altera saldo e histórico funciona na tela pequena',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final fonte = SorteadorProvider();
    addTearDown(fonte.dispose);
    fonte.partida = PartidaController(
        catalogo: CartaProvider.carregado,
        baralhoId: 'hipoteticamente',
        cartas: ['HI06', 'HI18'],
        embaralhar: false,
        sorteador: fonte.controller,
        configuracao: ConfiguracaoPartida(jogadores: [
          Jogador(id: 'a', nome: 'Ana', avatar: ''),
          Jogador(id: 'b', nome: 'Bia', avatar: ''),
        ], roda: [
          'a',
          'b'
        ], ordem: [
          'a',
          'b'
        ], primeiroJogador: 'a'));
    fonte.partida!.comprarCarta();
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: fonte, child: const MaterialApp(home: SorteadorPage())));
    await tester.pumpAndSettle();
    await tester.fling(find.byType(CartaWidget), const Offset(-240, 0), 1000);
    await tester.pumpAndSettle();
    expect(fonte.estado!.cartasConsumidas, hasLength(1));
    await tester.ensureVisible(find.text('Não'));
    await tester.tap(find.text('Não'));
    await tester.pumpAndSettle();
    expect(fonte.estado!.coins['a'], 1);
    await tester.fling(find.byType(CartaWidget), const Offset(-240, 0), 1000);
    await tester.pumpAndSettle();
    expect(fonte.estado!.jogadorAtual, 'b');
    await tester.fling(find.byType(CartaWidget), const Offset(240, 0), 1000);
    await tester.pumpAndSettle();
    expect(fonte.emHistorico, isTrue);
    expect(find.text('Voltar à carta atual'), findsNothing);
    await tester.fling(find.byType(CartaWidget), const Offset(-240, 0), 1000);
    await tester.pumpAndSettle();
    expect(fonte.emHistorico, isFalse);
    expect(fonte.estado!.coins['a'], 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'Preparar a roda exige dois jogadores e devolve configuração válida',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final fonte = SorteadorProvider();
    addTearDown(fonte.dispose);
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: fonte,
        child: const MaterialApp(
            home: DeckStartPage(baralhoSelecionado: 'bebaralho-br'))));
    await tester.pumpAndSettle();
    fonte.atualizarCartasSelecionadas(['assets/bebaralho-br/1.png']);
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    expect(find.byType(PlayerSelectionPage), findsOneWidget);
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'Usar esta roda'))
            .onPressed,
        isNull);
    await tester.tap(find.text('Adicionar jogador'));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'Usar esta roda'))
            .onPressed,
        isNull);
    await tester.tap(find.text('Adicionar jogador'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Usar esta roda'));
    await tester.pumpAndSettle();
    expect(find.byType(SorteadorPage), findsOneWidget);
    expect(find.text('Vez de Eu'), findsOneWidget);
    expect(fonte.estado!.jogadores, hasLength(2));
    await tester.fling(find.byType(CartaWidget), const Offset(-240, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Todas as cartas foram jogadas'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
