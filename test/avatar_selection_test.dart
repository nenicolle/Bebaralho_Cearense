import 'dart:io';
import 'package:bebaralho/features/sorteador/presentation/pages/edit_avatar_page.dart';
import 'package:bebaralho/models/player_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
      'Seletor mostra todos os avatares da pasta e permite escolher o último',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final arquivos = Directory('assets/profileImages')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.png'))
        .toList();
    expect(arquivos, hasLength(18));
    String? selecionado;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => EditarAvatarModal(
                            jogador: Jogador(nome: 'Ana', avatar: ''),
                            onAvatarSelecionado: (avatar) =>
                                selecionado = avatar)),
                    child: const Text('Avatares'))))));
    await tester.tap(find.text('Avatares'));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<GridView>(find.byType(GridView))
            .childrenDelegate
            .estimatedChildCount,
        arquivos.length);
    final ultimo = find.byWidgetPredicate((w) =>
        w is CircleAvatar &&
        w.backgroundImage == const AssetImage('assets/profileImages/18.png'));
    await tester.scrollUntilVisible(ultimo, 120,
        scrollable: find.descendant(
            of: find.byType(GridView), matching: find.byType(Scrollable)));
    await tester.tap(ultimo);
    await tester.pumpAndSettle();
    expect(selecionado, 'assets/profileImages/18.png');
    expect(tester.takeException(), isNull);
  });
}
