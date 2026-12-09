import 'dart:convert';
import 'dart:io';

import 'package:bebaralho/features/sorteador/controller/partida_controller.dart';
import 'package:bebaralho/features/sorteador/provider/carta_provider.dart';
import 'package:bebaralho/models/partida_model.dart';
import 'package:bebaralho/models/player_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late CartaProvider catalogo;
  setUp(() {
    catalogo = CartaProvider.deDocumento(jsonDecode(
      File('assets/cartas.json').readAsStringSync(),
    ) as Map<String, dynamic>);
  });

  PartidaController criar(List<String> imagens,
      {String baralho = 'hipoteticamente'}) {
    return PartidaController(
      catalogo: catalogo,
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
      baralhoId: baralho,
      cartas: imagens.map((imagem) => catalogo.porImagem(imagem).id).toList(),
      embaralhar: false,
    );
  }

  String hi(int numero) => 'assets/hipoteticamente/$numero.png';
  String br(int numero) => 'assets/bebaralho-br/$numero.png';
  String ce(int numero) => 'assets/bebaralho-cearense/$numero.jpg';

  for (final numero in [34, 45]) {
    test('CE$numero permite beber sem aplicar efeito de escolher alguém', () {
      final partida = criar([ce(numero), ce(1)], baralho: 'bebaralho-cearense');
      partida.comprarCarta();
      final decisao = partida.estado.decisaoPendente!;
      expect(decisao.elegiveis, ['b', 'c']);
      expect(partida.responder(decisao.id, 'beber'), isTrue);
      expect(partida.estado.decisaoPendente, isNull);
      expect(partida.estado.efeitos, isEmpty);
      expect(partida.estado.cartaResolvida, isTrue);
      expect(partida.responder(decisao.id, 'beber'), isFalse);
    });
    test('CE$numero aplica o efeito quando escolhe participante', () {
      final partida = criar([ce(numero), ce(1)], baralho: 'bebaralho-cearense');
      partida.comprarCarta();
      expect(
          partida.escolherJogadores(partida.estado.decisaoPendente!.id, ['b']),
          isTrue);
      expect(partida.estado.efeitos.single.jogadorId, numero == 34 ? 'a' : 'b');
    });
  }

  test('BR59 permite beber em vez de escolher participantes', () {
    final partida = criar([br(59), br(1)], baralho: 'bebaralho-br');
    partida.comprarCarta();
    expect(
        partida.responder(partida.estado.decisaoPendente!.id, 'beber'), isTrue);
    expect(partida.estado.decisaoPendente, isNull);
    expect(partida.estado.cartaResolvida, isTrue);
  });

  test('Remover o próximo escolhido continua com um participante existente',
      () {
    final partida = criar([br(17), br(1)], baralho: 'bebaralho-br');
    partida.comprarCarta();
    partida.escolherJogadores(partida.estado.decisaoPendente!.id, ['b']);
    expect(partida.removerJogador('b'), isTrue);
    partida.encerrarTurno();
    expect(partida.estado.jogadorAtual, 'c');
    expect(partida.estado.jogador('c').nome, 'Caio');
  });

  test('Sem alvos elegíveis resolve a carta sem criar decisão impossível', () {
    final partida = criar([ce(7), ce(1)], baralho: 'bebaralho-cearense');
    for (final id in ['b', 'c']) {
      partida.estado.efeitos.add(EfeitoPartida(
          id: 'pedra_$id',
          cartaId: 'HI64',
          jogadorId: id,
          descricao: 'Pedra',
          imune: true,
          cicloTermino: 1));
    }
    partida.comprarCarta();
    expect(partida.estado.decisaoPendente, isNull);
    expect(partida.estado.cartaResolvida, isTrue);
    expect(partida.estado.avisos.last, contains('Não há jogadores elegíveis'));
    expect(partida.encerrarTurno(), isTrue);
  });

  test('Vários vencedores recebem seus coins sem selecionar cinco pessoas', () {
    final partida = criar([hi(73), hi(19)]);
    partida.comprarCarta();
    partida.responder(partida.estado.decisaoPendente!.id, '1');
    partida.escolherJogadores(partida.estado.decisaoPendente!.id, ['b', 'c']);
    expect(partida.estado.coins, {'a': 0, 'b': 1, 'c': 1});
  });

  test('Afastamento coletivo aceita todos e a partida encontra um retorno', () {
    final partida = criar([ce(58), ce(1)], baralho: 'bebaralho-cearense');
    partida.comprarCarta();
    partida.responder(partida.estado.decisaoPendente!.id, '0');
    final decisao = partida.estado.decisaoPendente!;
    expect(partida.escolherJogadores(decisao.id, ['a', 'b', 'c']), isTrue);
    partida.encerrarTurno();
    expect(partida.estado.jogadorAtual, 'a');
    expect(partida.estado.aguardandoRetorno, isFalse);
  });

  test('Imunidade impede efeitos coletivos novos e expira sem travar escolhas',
      () {
    final partida = criar([hi(65), hi(54), hi(19), hi(21)]);
    partida.comprarCarta();
    partida.encerrarTurno();
    partida.comprarCarta();
    expect(partida.estado.efeitos.where((efeito) => efeito.jogadorId == 'a'),
        hasLength(1));
    expect(partida.estado.efeitos.where((efeito) => efeito.jogadorId == 'b'),
        hasLength(1));
    partida.encerrarTurno();
    partida.comprarCarta();
    partida.encerrarTurno();
    expect(partida.estado.jogadorAtual, 'a');
    expect(partida.efeitos.estaImune(partida.estado, 'a'), isFalse);
  });

  test(
      'Efeito de três ciclos expira após inversão e recompensa depende do grupo',
      () {
    final partida = criar([
      hi(61),
      hi(55),
      hi(19),
      hi(21),
      hi(25),
      hi(27),
      hi(31),
      hi(32),
      hi(33)
    ]);
    partida.comprarCarta();
    partida.encerrarTurno();
    partida.comprarCarta();
    partida.responder(partida.estado.decisaoPendente!.id, '1');
    partida.encerrarTurno();
    for (var turno = 0; turno < 6; turno++) {
      partida.comprarCarta();
      partida.encerrarTurno();
    }
    expect(partida.estado.ciclo, 3);
    expect(partida.estado.efeitos, isEmpty);
    expect(partida.estado.coins['a'], 0);
    final resultado = partida.estado.resultadosPendentes.single;
    expect(partida.confirmarResultadoEfeito(resultado.id, true), isTrue);
    expect(partida.confirmarResultadoEfeito(resultado.id, true), isFalse);
    expect(partida.estado.coins['a'], 1);
  });

  test('Todos afastados por tempo aguardam o cronômetro sem encerrar a partida',
      () {
    final partida = criar([hi(62), hi(19)]);
    partida.estado.efeitos.add(EfeitoPartida(
        id: 'c_fora',
        cartaId: 'HI61',
        jogadorId: 'c',
        descricao: 'Afastado por tempo',
        afastamento: true,
        tempoRestante: const Duration(minutes: 10)));
    partida.comprarCarta();
    partida.escolherJogadores(partida.estado.decisaoPendente!.id, ['b']);
    partida.encerrarTurno();
    expect(partida.estado.aguardandoRetorno, isTrue);
    partida.transcorrerTempo(const Duration(minutes: 10));
    expect(partida.estado.aguardandoRetorno, isFalse);
    expect(partida.estado.encerrada, isFalse);
    expect(partida.estado.comprasPendentes, 1);
  });

  test('Resposta aplica coins uma vez e impede compra enquanto houver decisão',
      () {
    final partida = criar([hi(7), hi(19)]);
    partida.comprarCarta();
    final decisao = partida.estado.decisaoPendente!;
    expect(partida.comprarCarta(), isFalse);
    expect(partida.encerrarTurno(), isFalse);
    expect(partida.responder(decisao.id, '1'), isTrue);
    expect(partida.responder(decisao.id, '1'), isFalse);
    expect(partida.estado.coins['a'], 1);
    expect(partida.encerrarTurno(), isTrue);
    expect(partida.estado.jogadorAtual, 'b');
    expect(partida.encerrarTurno(), isFalse);
  });

  test('Extra é imediata, permanece no turno e programa perda da próxima vez',
      () {
    final partida = criar([hi(58), hi(19), hi(21), hi(25), hi(27)]);
    partida.comprarCarta();
    partida.responder(partida.estado.decisaoPendente!.id, '0');
    expect(partida.estado.comprasPendentes, 1);
    expect(partida.encerrarTurno(), isFalse);
    partida.comprarCarta();
    expect(partida.estado.jogadorAtual, 'a');
    partida.encerrarTurno();
    partida.comprarCarta();
    partida.encerrarTurno();
    partida.comprarCarta();
    partida.encerrarTurno();
    expect(partida.estado.jogadorAtual, 'b');
  });

  test('Inversão muda próximo turno sem mudar assentos', () {
    final partida = criar([hi(55), hi(19)]);
    partida.comprarCarta();
    partida.responder(partida.estado.decisaoPendente!.id, '1');
    partida.encerrarTurno();
    expect(partida.estado.jogadorAtual, 'c');
    expect(partida.estado.roda, ['a', 'b', 'c']);
  });

  test('Afastamento cancela extras e volta com duas compras adicionais', () {
    final partida = criar([br(37), br(1), br(2), br(3), br(4), br(5)],
        baralho: 'bebaralho-br');
    partida.comprarCarta();
    partida.encerrarTurno();
    partida.comprarCarta();
    partida.encerrarTurno();
    partida.comprarCarta();
    partida.encerrarTurno();
    expect(partida.estado.jogadorAtual, 'a');
    expect(partida.estado.comprasPendentes, 3);
  });

  test('Coin não fica negativo e vitória aos sete encerra a partida', () {
    final partida = criar([hi(11), hi(19)]);
    partida.comprarCarta();
    partida.responder(partida.estado.decisaoPendente!.id, '0');
    expect(partida.estado.coins['a'], 0);
    partida.ajustarCoins('a', 7);
    expect(partida.estado.vencedor, 'a');
    expect(partida.estado.encerrada, isTrue);
    expect(partida.comprarCarta(), isFalse);
  });

  test('Monte acaba sem reciclar e reinício apaga estado anterior', () {
    final partida = criar([hi(58)]);
    partida.comprarCarta();
    partida.responder(partida.estado.decisaoPendente!.id, '0');
    expect(partida.estado.encerrada, isFalse);
    expect(partida.comprarCarta(), isFalse);
    expect(partida.estado.comprasNaoAtendidas, 1);
    partida.encerrarTurno();
    expect(partida.estado.encerrada, isTrue);
    partida.reiniciar(embaralhar: false);
    expect(partida.estado.coins.values, everyElement(0));
    expect(partida.estado.efeitos, isEmpty);
    expect(partida.estado.cartasGuardadas, isEmpty);
    expect(partida.estado.decisaoPendente, isNull);
    expect(partida.estado.encerrada, isFalse);
    expect(partida.estado.cartasConsumidas, isEmpty);
  });

  test('Carta guardada pode ser usada fora do turno uma única vez', () {
    final partida = criar([hi(69), hi(19)]);
    partida.comprarCarta();
    final guardada = partida.estado.cartasGuardadas.single;
    partida.encerrarTurno();
    expect(partida.usarCartaGuardada(guardada.id), isTrue);
    expect(partida.usarCartaGuardada(guardada.id), isFalse);
    expect(partida.estado.jogadorAtual, 'b');
  });

  test('Dois participantes elegíveis para três alvos reduz escolha a um', () {
    final partida = criar([br(59), br(1)], baralho: 'bebaralho-br');
    partida.comprarCarta();
    final decisao = partida.estado.decisaoPendente!;
    expect(decisao.quantidade, 1);
    expect(partida.escolherJogadores(decisao.id, ['b']), isTrue);
    expect(partida.estado.decisaoPendente, isNull);
  });
}
