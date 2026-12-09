import 'package:bebaralho/features/sorteador/controller/sorteador_provider.dart';
import 'package:bebaralho/core/tutorial_pagina.dart';
import 'package:bebaralho/features/sorteador/presentation/pages/player_selection.dart';
import 'package:bebaralho/features/sorteador/provider/carta_provider.dart';
import 'package:bebaralho/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(CartaProvider.carregarCartas);

  testWidgets('Abre os baralhos automaticamente se o vídeo falhar',
      (tester) async {
    SharedPreferences.setMockInitialValues({'tutorial_pagina_inicio': true});
    PackageInfo.setMockInitialValues(
      appName: 'Bebaralho Cearense',
      packageName: 'com.example.estudos',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Toque para iniciar'), findsNothing);
    expect(find.text('Criar'), findsOneWidget);
    expect(find.text('Mixar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cada X avança a dica e o tutorial não reaparece ao reabrir',
      (tester) async {
    SharedPreferences.setMockInitialValues({'tutorial_exibido': true});
    final provider = SorteadorProvider();
    addTearDown(provider.dispose);
    final app = ChangeNotifierProvider.value(
      value: provider,
      child: const MyApp(),
    );

    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.byKey(const ValueKey('popover_tutorial'))).dx,
      tester.getCenter(find.byKey(const ValueKey('capas_baralhos'))).dx,
    );
    for (final titulo in [
      'Baralhos disponíveis',
      'Criar um baralho',
      'Misturar baralhos',
    ]) {
      expect(find.text(titulo), findsOneWidget);
      await tester.tap(find.byTooltip('Fechar dica'));
      await tester.pumpAndSettle();
      expect(find.text(titulo), findsNothing);
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Fechar dica'), findsNothing);
    expect(find.text('Criar'), findsOneWidget);

    final capa = find.bySemanticsLabel('Bebaralho Cearense');
    await tester.tap(capa);
    await tester.pumpAndSettle();
    for (final titulo in [
      'Preparar a partida',
      'Escolher o que entra no jogo',
    ]) {
      expect(find.text(titulo), findsOneWidget);
      await tester.tap(find.byTooltip('Fechar dica'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    await tester.tap(capa);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Fechar dica'), findsNothing);
    expect(find.text('Editar baralho'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Explica os controles quando o primeiro jogador é adicionado',
      (tester) async {
    SharedPreferences.setMockInitialValues(
        {'tutorial_pagina_preparar_roda': true});
    const app = TutoriaisAtivos(
      child: MaterialApp(
        home: PlayerSelectionPage(
          configurarPartida: true,
          baralhoSelecionado: 'bebaralho-cearense',
        ),
      ),
    );
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Fechar dica'), findsNothing);

    await tester.tap(find.byTooltip('Adicionar jogador'));
    await tester.pumpAndSettle();
    for (final titulo in [
      'Editar o nome',
      'Trocar o avatar',
      'Remover da roda',
      'Mudar a ordem',
    ]) {
      expect(find.text(titulo), findsOneWidget);
      await tester.tap(find.byTooltip('Fechar dica'));
      await tester.pumpAndSettle();
    }
    expect(find.byTooltip('Fechar dica'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Fechar dica'), findsNothing);
    expect(find.text('Eu'), findsOneWidget);
  });
}
