import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:bebaralho/features/sorteador/provider/carta_provider.dart';

void main() {
  test('Catálogo rejeita IDs duplicados e operações desconhecidas', () {
    Map<String, dynamic> ler() =>
        jsonDecode(File('assets/cartas.json').readAsStringSync())
            as Map<String, dynamic>;
    final duplicado = ler();
    duplicado['baralhos'][0]['cartas'][1]['id'] = 'CE01';
    expect(() => CartaProvider.deDocumento(duplicado), throwsFormatException);
    final regraInvalida = ler();
    regraInvalida['baralhos'][0]['cartas'][0]['regras'][0]['tipo'] =
        'executar_script';
    expect(
        () => CartaProvider.deDocumento(regraInvalida), throwsFormatException);
  });
  test(
      'Catálogo usa IDs únicos e somente imagens existentes sem duplicata HI03',
      () {
    final documento = jsonDecode(File('assets/cartas.json').readAsStringSync())
        as Map<String, dynamic>;
    expect(documento['versaoSchema'], 2);
    final baralhos = documento['baralhos'] as List;
    final contagens = <String, int>{};
    final imagens = <String>{};
    final identificadores = <String>{};
    for (final baralho in baralhos) {
      final cartas = baralho['cartas'] as List;
      contagens[baralho['id'] as String] = cartas.length;
      for (final carta in cartas) {
        expect(identificadores.add(carta['id'] as String), isTrue);
        final imagem = carta['imagem'] as String;
        expect(imagens.add(imagem), isTrue);
        expect(File(imagem).existsSync(), isTrue, reason: imagem);
        expect(carta['regras'], isA<List>());
      }
    }
    expect(contagens, {
      'bebaralho-cearense': 98,
      'hipoteticamente': 79,
      'bebaralho-br': 76,
    });
    expect(imagens, isNot(contains('assets/hipoteticamente/3.png')));
    final xiringador = CartaProvider.deDocumento(documento).porId('CE98');
    expect(xiringador.nome, 'XIRINGADOR');
    expect(xiringador.imagem, 'assets/bebaralho-cearense/98.jpg');
    final brasileiras = (baralhos.last['cartas'] as List);
    expect(brasileiras[41]['nome'], 'Fiuk vendendo guitarra');
    expect(brasileiras[41]['texto'], contains('pagar o aluguel'));
  });
}
