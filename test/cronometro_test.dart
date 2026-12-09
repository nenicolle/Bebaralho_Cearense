import 'dart:convert';
import 'dart:io';
import 'package:bebaralho/features/sorteador/controller/sorteador_provider.dart';
import 'package:bebaralho/features/sorteador/provider/carta_provider.dart';
import 'package:bebaralho/models/partida_model.dart';
import 'package:bebaralho/models/player_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Sem cronômetro visual, efeitos pausam em segundo plano',
      (tester) async {
    final catalogo = CartaProvider.deDocumento(
        jsonDecode(File('assets/cartas.json').readAsStringSync())
            as Map<String, dynamic>);
    var agora = DateTime(2026, 11, 14);
    final fonte = SorteadorProvider(catalogo: catalogo, agora: () => agora);
    addTearDown(fonte.dispose);
    fonte.trocarBaralho('bebaralho-cearense');
    fonte.atualizarCartasSelecionadas(['assets/bebaralho-cearense/76.jpg']);
    fonte.iniciarPartida(ConfiguracaoPartida(jogadores: [
      Jogador(id: 'a', nome: 'Ana', avatar: ''),
      Jogador(id: 'b', nome: 'Bia', avatar: ''),
    ], roda: [
      'a',
      'b'
    ], ordem: [
      'a',
      'b'
    ], primeiroJogador: 'a'));
    fonte.responder(fonte.estado!.decisaoPendente!.id, '0');
    agora = agora.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(fonte.estado!.cronometros, isEmpty);
    fonte.didChangeAppLifecycleState(AppLifecycleState.paused);
    agora = agora.add(const Duration(minutes: 5));
    await tester.pump(const Duration(minutes: 5));
    expect(fonte.estado!.cronometros, isEmpty);
    expect(fonte.estado!.efeitos.single.tempoRestante,
        const Duration(seconds: 1199));
    fonte.didChangeAppLifecycleState(AppLifecycleState.resumed);
    agora = agora.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(fonte.estado!.cronometros, isEmpty);
    expect(fonte.estado!.efeitos.single.tempoRestante,
        const Duration(seconds: 1198));
  });
}
