import 'dart:convert';
import 'package:bebaralho/features/sorteador/controller/jogadores_controller.dart';
import 'package:bebaralho/models/player_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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

  test(
      'Cadastro rejeita ID repetido e mais de cinco jogadores sem sobrescrever',
      () async {
    SharedPreferences.setMockInitialValues({});
    final cadastro = JogadoresController();
    final jogador = Jogador(id: 'a', nome: 'Ana', avatar: '');
    await cadastro.salvar([jogador]);
    await expectLater(cadastro.salvar([jogador, jogador]), throwsArgumentError);
    await expectLater(
        cadastro.salvar(List.generate(
            6,
            (indice) =>
                Jogador(id: '$indice', nome: 'Pessoa $indice', avatar: ''))),
        throwsArgumentError);
    expect((await cadastro.carregar()).single.id, 'a');
  });
}
