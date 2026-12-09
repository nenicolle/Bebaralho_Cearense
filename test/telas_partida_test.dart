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

  testWidgets('Beber aparece junto dos participantes e encerra a escolha',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final fonte = SorteadorProvider();
    addTearDown(fonte.dispose);
    fonte.partida = PartidaController(
      catalogo: CartaProvider.carregado,
      baralhoId: 'bebaralho-cearense',
      cartas: ['CE34'],
      embaralhar: false,
      configuracao: ConfiguracaoPartida(jogadores: [
        Jogador(id: 'a', nome: 'Ana', avatar: ''),
        Jogador(id: 'b', nome: 'Bia', avatar: '')
      ], roda: [
        'a',
        'b'
      ], ordem: [
        'a',
        'b'
      ], primeiroJogador: 'a'),
    );
    fonte.partida!.comprarCarta();
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: fonte, child: const MaterialApp(home: SorteadorPage())));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilterChip, 'Bia'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Beber'), findsOneWidget);
    expect(find.text('Confirmar escolha'), findsNothing);
    await tester.tap(find.text('Beber'));
    await tester.pumpAndSettle();
    expect(fonte.estado!.decisaoPendente, isNull);
    expect(fonte.estado!.efeitos, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('O último toque encerra a escolha de vários jogadores',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final fonte = SorteadorProvider();
    addTearDown(fonte.dispose);
    final partida = PartidaController(
      catalogo: CartaProvider.carregado,
      baralhoId: 'bebaralho-cearense',
      cartas: ['CE58'],
      embaralhar: false,
      configuracao: ConfiguracaoPartida(
        jogadores: [
          Jogador(id: 'a', nome: 'Ana', avatar: ''),
          Jogador(id: 'b', nome: 'Bia', avatar: ''),
          Jogador(id: 'c', nome: 'Caio', avatar: ''),
        ],
        roda: ['a', 'b', 'c'],
        ordem: ['a', 'b', 'c'],
        primeiroJogador: 'a',
      ),
    );
    fonte.partida = partida;
    partida.comprarCarta();
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: fonte, child: const MaterialApp(home: SorteadorPage())));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selecionar'));
    await tester.pumpAndSettle();
    expect(find.text('Quantos jogadores?'), findsOneWidget);
    final elegiveis = List.of(fonte.estado!.decisaoPendente!.elegiveis);
    fonte.adicionarParticipante('Dani');
    expect(fonte.participantes.last.nome, 'Dani');
    expect(fonte.estado!.decisaoPendente!.elegiveis, elegiveis);
    await tester.tap(find.text('2 jogadores'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Bia'));
    await tester.pumpAndSettle();
    expect(fonte.estado!.decisaoPendente, isNotNull);
    expect(find.text('Confirmar escolha'), findsNothing);
    await tester.tap(find.widgetWithText(FilterChip, 'Caio'));
    await tester.pumpAndSettle();
    expect(fonte.estado!.decisaoPendente, isNull);
    expect(fonte.estado!.efeitos.map((efeito) => efeito.jogadorId),
        unorderedEquals(['b', 'c']));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final baralho in ['bebaralho-br', 'hipoteticamente']) {
    testWidgets('Ignorar ordem fica disponível apenas fora de $baralho',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final fonte = SorteadorProvider();
      addTearDown(fonte.dispose);
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: fonte,
        child: MaterialApp(home: DeckStartPage(baralhoSelecionado: baralho)),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Preparar jogadores'));
      await tester.pumpAndSettle();
      expect(find.text('Máximo de 6 jogadores'), findsOneWidget);
      final ignorar = find.text('Fazer nossa própria regra');
      expect(ignorar,
          baralho == 'hipoteticamente' ? findsNothing : findsOneWidget);
      if (baralho != 'hipoteticamente') {
        expect(tester.getTopLeft(ignorar).dy,
            greaterThan(tester.getBottomLeft(find.text('Sortear ordem')).dy));
        await tester.tap(ignorar);
        await tester.pumpAndSettle();
        expect(find.byType(SorteadorPage), findsOneWidget);
        expect(fonte.partida, isNull);
        final anterior = fonte.controller.cartaAtualIndex;
        fonte.proximaCarta();
        expect(fonte.controller.cartaAtualIndex, anterior + 1);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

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
    await tester.tap(find.bySemanticsLabel('Preparar jogadores'));
    await tester.pumpAndSettle();
    expect(find.byType(PlayerSelectionPage), findsOneWidget);
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'COMEÇAR'))
            .onPressed,
        isNull);
    await tester.tap(find.byTooltip('Adicionar jogador'));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'COMEÇAR'))
            .onPressed,
        isNull);
    await tester.tap(find.byTooltip('Adicionar jogador'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_drop_up), findsNothing);
    expect(find.byIcon(Icons.arrow_drop_down), findsNothing);
    final card =
        find.ancestor(of: find.text('Eu'), matching: find.byType(Card));
    final arrasto =
        await tester.startGesture(tester.getTopLeft(card) + const Offset(6, 6));
    await tester.pump(const Duration(milliseconds: 600));
    await arrasto.moveBy(const Offset(0, 1));
    await tester.pump();
    await arrasto.moveBy(const Offset(0, 160));
    await tester.pump(const Duration(milliseconds: 300));
    await arrasto.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Jogador 2')).dy,
        lessThan(tester.getTopLeft(find.text('Eu')).dy));
    final comecar = find.widgetWithText(ElevatedButton, 'COMEÇAR');
    expect(tester.getBottomLeft(comecar).dy, 834);
    await tester.tap(comecar);
    await tester.pumpAndSettle();
    expect(find.byType(SorteadorPage), findsOneWidget);
    expect(find.text('Vez de Jogador 2'), findsOneWidget);
    expect(
        find.ancestor(
            of: find.byType(AppBar),
            matching: find.byWidgetPredicate(
                (w) => w is ClipPath && w.clipper is WaveClipper)),
        findsOneWidget);
    expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_back)).color, Colors.white);
    expect(
        tester.widget<Icon>(find.byIcon(Icons.more_vert)).color, Colors.white);
    final avatar = find.byType(CircleAvatar);
    expect(tester.widget<CircleAvatar>(avatar).backgroundImage,
        const AssetImage('assets/profileImages/0.png'));
    expect(tester.getTopLeft(avatar).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.byType(AppBar)).dy));
    expect(tester.getBottomLeft(find.text('Vez de Jogador 2')).dy,
        lessThan(tester.getTopLeft(find.byType(CartaWidget)).dy));
    expect(fonte.estado!.jogadorAtual,
        fonte.estado!.jogadores.firstWhere((j) => j.nome == 'Jogador 2').id);
    expect(fonte.estado!.jogadores, hasLength(2));
    await tester.fling(find.byType(CartaWidget), const Offset(-240, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Todas as cartas foram jogadas'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
