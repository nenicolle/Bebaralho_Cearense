import 'dart:convert';
import 'dart:io';
import 'package:bebaralho/features/sorteador/controller/sorteador_provider.dart';
import 'package:bebaralho/features/sorteador/controller/partida_controller.dart';
import 'package:bebaralho/features/sorteador/provider/carta_provider.dart';
import 'package:bebaralho/models/partida_model.dart';
import 'package:bebaralho/models/player_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
      'Fim de partida com uma carta permite rever a última e voltar ao encerramento',
      () {
    final catalogo = CartaProvider.deDocumento(
        jsonDecode(File('assets/cartas.json').readAsStringSync())
            as Map<String, dynamic>);
    final fonte = SorteadorProvider(catalogo: catalogo);
    addTearDown(fonte.dispose);
    fonte.atualizarCartasSelecionadas(['assets/bebaralho-cearense/1.jpg']);
    fonte.proximaCarta();
    expect(fonte.controller.jogoFinalizado, isTrue);
    expect(fonte.podeVoltarCarta, isTrue);
    fonte.voltarCarta();
    expect(fonte.cartaAtual, 'assets/bebaralho-cearense/1.jpg');
    expect(fonte.emHistorico, isTrue);
    fonte.proximaCarta();
    expect(fonte.emHistorico, isFalse);
    expect(fonte.controller.jogoFinalizado, isTrue);
  });
  test(
      'Provider permite comprar ao retomar depois de todos afastados por tempo',
      () {
    final catalogo = CartaProvider.deDocumento(
        jsonDecode(File('assets/cartas.json').readAsStringSync())
            as Map<String, dynamic>);
    final fonte = SorteadorProvider(catalogo: catalogo);
    addTearDown(fonte.dispose);
    fonte.partida = PartidaController(
        catalogo: catalogo,
        baralhoId: 'hipoteticamente',
        sorteador: fonte.controller,
        embaralhar: false,
        cartas: ['HI61', 'HI18'],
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
    fonte.escolherJogadores(fonte.estado!.decisaoPendente!.id, ['b']);
    fonte.proximaCarta();
    expect(fonte.estado!.aguardandoRetorno, isTrue);
    fonte.partida!.transcorrerTempo(const Duration(minutes: 10));
    expect(fonte.podeAvancar, isTrue);
    fonte.proximaCarta();
    expect(fonte.cartaAtual, 'assets/hipoteticamente/19.png');
  });
  test('Rever carta anterior não reaplica coins nem altera turno ou consumo',
      () {
    final catalogo = CartaProvider.deDocumento(
        jsonDecode(File('assets/cartas.json').readAsStringSync())
            as Map<String, dynamic>);
    final fonte = SorteadorProvider(catalogo: catalogo);
    addTearDown(fonte.dispose);
    fonte.partida = PartidaController(
        catalogo: catalogo,
        baralhoId: 'hipoteticamente',
        sorteador: fonte.controller,
        embaralhar: false,
        cartas: ['HI06', 'HI18', 'HI20'],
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
    fonte.responder(fonte.estado!.decisaoPendente!.id, '1');
    fonte.proximaCarta();
    expect(fonte.estado!.jogadorAtual, 'b');
    expect(fonte.estado!.coins['a'], 1);
    expect(fonte.cartaAtual, 'assets/hipoteticamente/19.png');
    expect(fonte.voltarCarta(), isTrue);
    expect(fonte.cartaAtual, 'assets/hipoteticamente/7.png');
    expect(fonte.emHistorico, isTrue);
    expect(fonte.voltarCarta(), isFalse);
    fonte.proximaCarta();
    expect(fonte.emHistorico, isFalse);
    expect(fonte.cartaAtual, 'assets/hipoteticamente/19.png');
    expect(fonte.estado!.jogadorAtual, 'b');
    expect(fonte.estado!.coins['a'], 1);
    expect(fonte.estado!.cartasConsumidas, hasLength(2));
    fonte.iniciarNovaPartida();
    expect(fonte.emHistorico, isFalse);
    expect(fonte.podeVoltarCarta, isFalse);
  });
}
