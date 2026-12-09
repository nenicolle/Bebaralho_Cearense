import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bebaralho/models/player_model.dart';
import 'package:bebaralho/models/partida_model.dart';

class JogadoresController {
  Future<List<Jogador>> carregar() async {
    final preferencias = await SharedPreferences.getInstance();
    final conteudo = preferencias.getString('jogadores');
    if (conteudo == null) return [];
    final dados = jsonDecode(conteudo) as List;
    final jogadores = dados
        .map((dado) => Jogador.fromJson(Map<String, dynamic>.from(dado as Map)))
        .toList();
    // Persiste os IDs gerados para cadastros antigos na primeira leitura.
    if (dados.any((dado) => dado['id'] == null)) await salvar(jogadores);
    return jogadores;
  }

  Future<void> salvar(List<Jogador> jogadores) async {
    if (jogadores.length > 5 ||
        jogadores.map((jogador) => jogador.id).toSet().length !=
            jogadores.length ||
        jogadores.any(
            (jogador) => jogador.id.isEmpty || jogador.nome.trim().isEmpty)) {
      throw ArgumentError(
          'Cadastro inválido: use até cinco jogadores com IDs únicos.');
    }
    final preferencias = await SharedPreferences.getInstance();
    await preferencias.setString('jogadores',
        jsonEncode(jogadores.map((jogador) => jogador.toJson()).toList()));
  }

  Future<Map<String, dynamic>> carregarOrganizacao() async {
    final preferencias = await SharedPreferences.getInstance();
    final conteudo = preferencias.getString('organizacao_jogadores');
    return conteudo == null
        ? {}
        : Map<String, dynamic>.from(jsonDecode(conteudo) as Map);
  }

  Future<void> salvarOrganizacao(ConfiguracaoPartida configuracao) async {
    final preferencias = await SharedPreferences.getInstance();
    await preferencias.setString(
        'organizacao_jogadores',
        jsonEncode({
          'roda': configuracao.roda,
          'ordem': configuracao.ordem,
          'primeiro': configuracao.primeiroJogador,
        }));
  }
}
