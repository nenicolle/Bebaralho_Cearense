import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:bebaralho/models/carta_model.dart';

/// Catálogo validado: não sorteia nem armazena estado de partida.
class CartaProvider {
  static CartaProvider? _carregado;
  final Map<String, List<CartaModel>> baralhos;
  final Map<String, CartaModel> _porId;
  final Map<String, CartaModel> _porImagem;
  CartaProvider._(this.baralhos, this._porId, this._porImagem);
  static CartaProvider get carregado =>
      _carregado ??
      (throw StateError('Carregue o catálogo antes de iniciar o aplicativo.'));
  static Future<CartaProvider> carregarCartas() async {
    final documento =
        jsonDecode(await rootBundle.loadString('assets/cartas.json'));
    return _carregado =
        CartaProvider.deDocumento(Map<String, dynamic>.from(documento as Map));
  }

  factory CartaProvider.deDocumento(Map<String, dynamic> documento) {
    if (documento['versaoSchema'] != 2 || documento['baralhos'] is! List) {
      throw const FormatException('Formato do catálogo não suportado.');
    }
    final baralhos = <String, List<CartaModel>>{};
    final identificadores = <String, CartaModel>{};
    final imagens = <String, CartaModel>{};
    for (final dados in documento['baralhos'] as List) {
      final identificador = dados['id'] as String;
      if (baralhos.containsKey(identificador)) {
        throw const FormatException('Baralho duplicado.');
      }
      final cartas = (dados['cartas'] as List).map((dadosCarta) {
        final carta =
            CartaModel.deJson(Map<String, dynamic>.from(dadosCarta as Map));
        if (carta.baralhoId != identificador ||
            carta.id.isEmpty ||
            identificadores.containsKey(carta.id) ||
            imagens.containsKey(carta.imagem) ||
            !carta.imagem.startsWith('assets/$identificador/') ||
            carta.imagem.contains('..') ||
            carta.regras.isEmpty) {
          throw FormatException('Carta inválida ou duplicada: ${carta.id}');
        }
        identificadores[carta.id] = carta;
        imagens[carta.imagem] = carta;
        return carta;
      }).toList();
      if (cartas.isEmpty) throw const FormatException('Baralho vazio.');
      baralhos[identificador] = List.unmodifiable(cartas);
    }
    return CartaProvider._(Map.unmodifiable(baralhos),
        Map.unmodifiable(identificadores), Map.unmodifiable(imagens));
  }
  CartaModel porId(String identificador) =>
      _porId[identificador] ??
      (throw ArgumentError('Carta desconhecida: $identificador'));
  CartaModel porImagem(String imagem) =>
      _porImagem[imagem] ??
      (throw ArgumentError('Imagem fora do catálogo: $imagem'));
}
