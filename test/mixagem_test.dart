import 'package:bebaralho/features/mixagem/mixagem_controller.dart';
import 'package:bebaralho/features/sorteador/controller/sorteador_provider.dart';
import 'package:bebaralho/features/sorteador/provider/carta_provider.dart';
import 'package:bebaralho/models/partida_model.dart';
import 'package:bebaralho/models/player_model.dart';
import 'package:bebaralho/models/carta_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late CartaProvider catalogo;
  setUpAll(() async => catalogo = await CartaProvider.carregarCartas());
  ConfiguracaoPartida roda() => ConfiguracaoPartida(
      jogadores: [Jogador(id: 'a', nome: 'Ana'), Jogador(id: 'b', nome: 'Bia')],
      roda: ['a', 'b'],
      ordem: ['a', 'b'],
      primeiroJogador: 'a');

  test('Hipoteticamente na mistura inclui apenas os onze desafios sem coins',
      () {
    final mix = MixagemController(catalogo);
    addTearDown(mix.dispose);
    mix.usarCompleto('hipoteticamente');
    expect(mix.idsMisturados.toSet(), {
      'HI01',
      'HI02',
      'HI62',
      'HI64',
      'HI68',
      'HI73',
      'HI74',
      'HI75',
      'HI76',
      'HI77',
      'HI79'
    });
    expect(mix.baralho('hipoteticamente').cartas, hasLength(11));
    expect(mix.quantidadeCartas, 11);
    expect(() => mix.confirmarPersonalizado('hipoteticamente', ['HI06']),
        throwsArgumentError);
    expect(() => mix.confirmarPersonalizado('hipoteticamente', ['HI04']),
        throwsArgumentError);
    expect(() => mix.confirmarPersonalizado('hipoteticamente', ['HI78']),
        throwsArgumentError);
    expect(catalogo.baralhos['hipoteticamente']!.length, greaterThan(11));
  });

  test('Coins são detectados em opções, uso, confirmação e recompensas futuras',
      () {
    for (final dados in <Map<String, dynamic>>[
      {
        'tipo': 'resposta',
        'opcoes': [
          {
            'id': 'a',
            'rotulo': 'Sim',
            'regras': [
              {'tipo': 'alterar_coins', 'quantidade': 1}
            ]
          }
        ]
      },
      {
        'tipo': 'guardar_carta',
        'ao_usar': [
          {'tipo': 'transferir_coin'}
        ]
      },
      {
        'tipo': 'escolher_jogadores',
        'ao_escolher': [
          {'tipo': 'trocar_coins'}
        ]
      },
      {'tipo': 'efeito_temporario', 'recompensa': 1},
    ]) {
      expect(RegraCarta.deJson(dados).envolveCoins, isTrue);
    }
  });

  test('Mistura mantém modos independentes, conjuntos exatos e sem duplicatas',
      () {
    final mix = MixagemController(catalogo);
    addTearDown(mix.dispose);
    expect(mix.idsMisturados, isEmpty);
    mix.usarCompleto('bebaralho-br');
    mix.confirmarPersonalizado('bebaralho-cearense', ['CE01', 'CE02', 'CE01']);
    expect(mix.quantidadeBaralhos, 2);
    expect(mix.idsMisturados.toSet(), {
      ...catalogo.baralhos['bebaralho-br']!.map((c) => c.id),
      'CE01',
      'CE02'
    });
    expect(mix.idsMisturados.length, mix.idsMisturados.toSet().length);
    mix.incluir('bebaralho-cearense', false);
    expect(mix.idsMisturados, isNot(contains('CE01')));
    mix.incluir('bebaralho-cearense', true);
    expect(mix.baralho('bebaralho-cearense').idsIncluidos, ['CE01', 'CE02']);
    mix.usarCompleto('bebaralho-cearense');
    expect(mix.baralho('bebaralho-cearense').modo, ModoSelecaoBaralho.completo);
    expect(mix.baralho('bebaralho-cearense').idsIncluidos, hasLength(98));
    mix.confirmarPersonalizado('bebaralho-cearense', []);
    expect(mix.baralho('bebaralho-cearense').selecionado, isFalse);
    expect(mix.quantidadeBaralhos, 1);
  });

  test('Personalização rejeita IDs externos sem alterar a escolha confirmada',
      () {
    final mix = MixagemController(catalogo);
    addTearDown(mix.dispose);
    mix.confirmarPersonalizado('bebaralho-br', ['BR01']);
    expect(() => mix.confirmarPersonalizado('bebaralho-br', ['CE01']),
        throwsArgumentError);
    expect(() => mix.confirmarPersonalizado('bebaralho-br', ['inexistente']),
        throwsArgumentError);
    expect(mix.idsMisturados, ['BR01']);
  });

  test(
      'Partida mista usa só as cartas incluídas, sem coins, e preserva reinício',
      () {
    final fonte = SorteadorProvider(catalogo: catalogo);
    addTearDown(fonte.dispose);
    fonte.iniciarMistura(['BR01', 'HI75', 'CE01', 'BR01'], organizacao: roda());
    expect(fonte.controller.idsSelecionados.toSet(), {'BR01', 'HI75', 'CE01'});
    expect(fonte.controller.cartasEmbaralhadas, hasLength(3));
    expect(fonte.estado!.cartaAtual, isNotNull);
    expect(fonte.usaCoins, isFalse);
    expect(fonte.partida!.adicionarJogador(Jogador(id: 'c', nome: 'Caio')),
        isTrue);
    fonte.partida!.ajustarCoins('a', 7);
    expect(fonte.estado!.vencedor, isNull);
    fonte.iniciarNovaPartida();
    expect(fonte.estado!.encerrada, isFalse);
    expect(fonte.controller.idsSelecionados.toSet(), {'BR01', 'HI75', 'CE01'});
    expect(fonte.estado!.coins['a'], 0);
  });

  test('Hipoteticamente separado continua completo e com vitória por coins',
      () {
    final fonte = SorteadorProvider(catalogo: catalogo);
    addTearDown(fonte.dispose);
    fonte.trocarBaralho('hipoteticamente');
    expect(fonte.controller.idsSelecionados, contains('HI06'));
    fonte.iniciarPartida(roda());
    expect(fonte.usaCoins, isTrue);
    fonte.partida!.ajustarCoins('a', 7);
    expect(fonte.estado!.vencedor, 'a');
  });

  test(
      'Mistura livre não permite HI e entradas inválidas preservam o jogo atual',
      () {
    final fonte = SorteadorProvider(catalogo: catalogo);
    addTearDown(fonte.dispose);
    fonte.iniciarMistura(['BR01', 'CE01'], semOrdem: true);
    expect(fonte.partida, isNull);
    fonte.proximaCarta();
    expect(fonte.controller.cartaAtualIndex, 1);
    expect(() => fonte.iniciarMistura([], semOrdem: true), throwsArgumentError);
    expect(() => fonte.iniciarMistura(['HI06'], semOrdem: true),
        throwsArgumentError);
    expect(() => fonte.iniciarMistura(['HI06'], organizacao: roda()),
        throwsArgumentError);
    expect(() => fonte.controller.selecionarIds(['HI78']), throwsArgumentError);
    expect(() => fonte.iniciarMistura(['inexistente'], semOrdem: true),
        throwsArgumentError);
    expect(fonte.controller.idsSelecionados.toSet(), {'BR01', 'CE01'});
    fonte.trocarBaralho('bebaralho-br');
    expect(() => fonte.controller.selecionarIds(['CE01']), throwsArgumentError);
  });
}
