import 'package:bebaralho/features/sorteador/controller/partida_controller.dart';
import 'package:bebaralho/features/sorteador/controller/sorteador_provider.dart';
import 'package:bebaralho/features/sorteador/presentation/pages/sorteador_page.dart';
import 'package:bebaralho/features/sorteador/presentation/widgets/carta_widget.dart';
import 'package:bebaralho/features/sorteador/provider/carta_provider.dart';
import 'package:bebaralho/models/partida_model.dart';
import 'package:bebaralho/models/player_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(CartaProvider.carregarCartas);

  SorteadorProvider criar(String baralho, List<String> cartas) {
    final fonte = SorteadorProvider();
    fonte.partida = PartidaController(
        catalogo: CartaProvider.carregado,
        configuracao: ConfiguracaoPartida(jogadores: [
          Jogador(id: 'a', nome: 'Ana', avatar: ''),
          Jogador(id: 'b', nome: 'Bia', avatar: ''),
        ], roda: [
          'a',
          'b'
        ], ordem: [
          'a',
          'b'
        ], primeiroJogador: 'a'),
        baralhoId: baralho,
        cartas: cartas,
        sorteador: fonte.controller,
        embaralhar: false);
    fonte.partida!.comprarCarta();
    return fonte;
  }

  testWidgets(
      'Tela navega somente pelo arrasto, sem cronômetro ou aviso de histórico',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final fonte = criar('bebaralho-cearense', ['CE04', 'CE05']);
    addTearDown(fonte.dispose);
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: fonte, child: const MaterialApp(home: SorteadorPage())));
    await tester.pumpAndSettle();
    for (final texto in [
      'Próxima carta',
      'Carta anterior',
      'Encerrar turno',
      'Cronômetros (0)'
    ]) {
      expect(find.text(texto), findsNothing);
    }
    expect(find.textContaining('coins'), findsNothing);
    expect(tester.getSize(find.byType(CartaWidget)).height, greaterThan(500));
    await tester.fling(find.byType(CartaWidget), const Offset(-240, 0), 1000);
    await tester.pumpAndSettle();
    expect(fonte.estado!.cartasConsumidas, hasLength(2));
    await tester.fling(find.byType(CartaWidget), const Offset(240, 0), 1000);
    await tester.pumpAndSettle();
    expect(fonte.emHistorico, isTrue);
    expect(find.textContaining('Revisando'), findsNothing);
    expect(find.textContaining('revisitando'), findsNothing);
    expect(find.text('Voltar à carta atual'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final baralho in ['bebaralho-br', 'hipoteticamente']) {
    testWidgets('Coins no painel e nos participantes apenas para $baralho',
        (tester) async {
      final hipoteticamente = baralho == 'hipoteticamente';
      final fonte = criar(baralho, hipoteticamente ? ['HI18'] : ['BR01']);
      addTearDown(fonte.dispose);
      await tester.pumpWidget(ChangeNotifierProvider.value(
          value: fonte, child: const MaterialApp(home: SorteadorPage())));
      await tester.pumpAndSettle();
      expect(find.textContaining('coins'),
          hipoteticamente ? findsOneWidget : findsNothing);
      await tester.tap(find.byTooltip('Opções da partida'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Participantes'));
      await tester.pumpAndSettle();
      expect(find.textContaining('coins'),
          hipoteticamente ? findsWidgets : findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
      'Participantes permitem editar nomes e avatares durante a partida',
      (tester) async {
    final fonte = criar('bebaralho-cearense', ['CE04', 'CE05']);
    addTearDown(fonte.dispose);
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: fonte, child: const MaterialApp(home: SorteadorPage())));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Opções da partida'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Participantes'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Adicionar participante'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Caio');
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    final adicionado = fonte.estado!.jogadores.last.id;

    for (final (anterior, novo) in [
      ('Ana', 'Aninha'),
      ('Bia', 'Beatriz'),
      ('Caio', 'Carlos'),
    ]) {
      final linha = find.widgetWithText(ListTile, anterior);
      expect(find.descendant(of: linha, matching: find.byType(CircleAvatar)),
          findsOneWidget);
      await tester.tap(find.text(anterior));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), novo);
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, novo), findsOneWidget);
    }

    expect(fonte.estado!.roda, ['a', 'b', adicionado]);
    expect(fonte.estado!.jogador(adicionado).nome, 'Carlos');
    expect(fonte.estado!.jogador(adicionado).avatar, Jogador.avatarPadrao);
    const novoAvatar = AssetImage('assets/profileImages/1.png');
    for (final (nome, id) in [('Aninha', 'a'), ('Carlos', adicionado)]) {
      await tester.tap(find.byTooltip('Editar avatar de $nome'));
      await tester.pumpAndSettle();
      final opcao = find.descendant(
        of: find.byType(GridView),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is CircleAvatar && widget.backgroundImage == novoAvatar,
        ),
      );
      await tester.tap(opcao);
      await tester.pumpAndSettle();
      expect(fonte.estado!.jogador(id).avatar, novoAvatar.assetName);
      expect(fonte.estado!.jogador(id).nome, nome);
    }
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();
    expect(find.text('Vez de Aninha'), findsOneWidget);
    expect(
        tester.widget<CircleAvatar>(find.byType(CircleAvatar)).backgroundImage,
        novoAvatar);
    await tester.tap(find.byTooltip('Opções da partida'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Participantes'));
    await tester.pumpAndSettle();
    final linha = find.widgetWithText(ListTile, 'Carlos');
    final avatar =
        find.descendant(of: linha, matching: find.byType(CircleAvatar));
    expect(tester.widget<CircleAvatar>(avatar).backgroundImage, novoAvatar);
  });

  testWidgets('Partida sem ordem também permite adicionar participantes',
      (tester) async {
    final fonte = criar('bebaralho-cearense', ['CE04', 'CE05']);
    addTearDown(fonte.dispose);
    fonte.iniciarSemOrdem(jogadores: List.of(fonte.estado!.jogadores));
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: fonte, child: const MaterialApp(home: SorteadorPage())));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Opções da partida'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Participantes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar participante'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Caio');
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    expect(fonte.participantes.map((jogador) => jogador.nome),
        ['Ana', 'Bia', 'Caio']);
    expect(fonte.estado, isNull);
  });
}
