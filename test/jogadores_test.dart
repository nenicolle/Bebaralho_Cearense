import 'dart:convert';
import 'package:bebaralho/features/sorteador/controller/jogadores_controller.dart';
import 'package:bebaralho/models/player_model.dart';
import 'package:bebaralho/models/partida_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Reabrir o cadastro preserva os avatares escolhidos', () async {
    SharedPreferences.setMockInitialValues({});
    final cadastro = JogadoresController();
    await cadastro.salvar([
      Jogador(id: 'a', nome: 'Ana', avatar: 'assets/profileImages/18.png'),
      Jogador(id: 'b', nome: 'Bia', avatar: 'assets/profileImages/17.png'),
    ]);
    final jogadores = await JogadoresController().carregar();
    expect(jogadores.map((j) => j.avatar),
        ['assets/profileImages/18.png', 'assets/profileImages/17.png']);
    expect(jogadores.map((j) => j.nome), ['Ana', 'Bia']);
    expect(jogadores.map((j) => j.id), ['a', 'b']);
    jogadores[0] =
        jogadores[0].copiarCom(avatar: 'assets/profileImages/18.png');
    await cadastro.salvar(jogadores);
    expect((await JogadoresController().carregar()).first.avatar,
        'assets/profileImages/18.png');
  });
  test('Jogador sem avatar usa a imagem zero', () {
    expect(Jogador.fromJson({'id': 'a', 'nome': 'Ana'}).avatar,
        'assets/profileImages/0.png');
    expect(Jogador.fromJson({'id': 'b', 'nome': 'Bia', 'avatar': ''}).avatar,
        'assets/profileImages/0.png');
  });
  test('Migrar cadastros preserva identidade após recarregar e editar',
      () async {
    SharedPreferences.setMockInitialValues({
      'jogadores': jsonEncode([
        {'nome': 'Ana', 'avatar': 'assets/profileImages/1.png'},
        {'nome': 'Ana', 'avatar': 'assets/profileImages/2.png'},
      ])
    });
    final cadastro = JogadoresController();
    final jogadores = await cadastro.carregar();
    expect(jogadores.map((jogador) => jogador.id).toSet(), hasLength(2));
    final primeiroId = jogadores.first.id;
    jogadores[0] =
        jogadores.first.copiarCom(nome: 'Aninha', avatar: 'outro.png');
    await cadastro.salvar(jogadores);
    final recuperados = await JogadoresController().carregar();
    expect(recuperados.first.id, primeiroId);
    expect(recuperados.first.nome, 'Aninha');
    expect(recuperados.first.avatar, 'outro.png');
  });

  test('Cadastro rejeita ID repetido e mais de seis jogadores sem sobrescrever',
      () async {
    SharedPreferences.setMockInitialValues({});
    final cadastro = JogadoresController();
    final jogador = Jogador(id: 'a', nome: 'Ana', avatar: '');
    await cadastro.salvar([jogador]);
    await expectLater(cadastro.salvar([jogador, jogador]), throwsArgumentError);
    await expectLater(
        cadastro.salvar(List.generate(
            7,
            (indice) =>
                Jogador(id: '$indice', nome: 'Pessoa $indice', avatar: ''))),
        throwsArgumentError);
    expect((await cadastro.carregar()).single.id, 'a');
  });

  test('Seis jogadores podem ser salvos e configurar uma partida', () async {
    SharedPreferences.setMockInitialValues({});
    final cadastro = JogadoresController();
    final jogadores = List.generate(
        6, (i) => Jogador(id: '$i', nome: 'Pessoa $i', avatar: ''));
    await cadastro.salvar(jogadores);
    final salvos = await cadastro.carregar();
    expect(salvos, hasLength(6));
    final ids = salvos.map((j) => j.id).toList();
    final configuracao = ConfiguracaoPartida(
        jogadores: salvos, roda: ids, ordem: ids, primeiroJogador: ids.first);
    expect(configuracao.jogadores, hasLength(6));
    expect(
        () => ConfiguracaoPartida(
            jogadores: [...salvos, Jogador(id: '7', nome: 'Extra', avatar: '')],
            roda: [...ids, '7'],
            ordem: [...ids, '7'],
            primeiroJogador: ids.first),
        throwsArgumentError);
  });
}
