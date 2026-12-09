import 'dart:math';
import 'package:bebaralho/models/carta_model.dart';
import '../provider/carta_provider.dart';

class SorteadorController {
  static const idMistura = 'mistura';
  final CartaProvider catalogo;
  final Random? aleatorio;
  String baralhoAtual = 'bebaralho-cearense';
  List<String> _selecionadas = [];
  List<String> _monte = [];
  int cartaAtualIndex = 0;
  SorteadorController({CartaProvider? catalogo, this.aleatorio})
      : catalogo = catalogo ?? CartaProvider.carregado {
    _selecionadas =
        this.catalogo.baralhos[baralhoAtual]!.map((carta) => carta.id).toList();
    embaralharCartas();
  }
  Map<String, int> get baralhos =>
      catalogo.baralhos.map((chave, cartas) => MapEntry(chave, cartas.length));
  List<String> get cartas => baralhoAtual == idMistura
      ? cartasSelecionadas
      : catalogo.baralhos[baralhoAtual]!.map((carta) => carta.imagem).toList();
  bool get contemHipoteticamente => _selecionadas
      .any((id) => catalogo.porId(id).baralhoId == 'hipoteticamente');
  List<String> get cartasSelecionadas =>
      _selecionadas.map((id) => catalogo.porId(id).imagem).toList();
  List<String> get idsSelecionados => List.unmodifiable(_selecionadas);
  List<String> get cartasEmbaralhadas =>
      _monte.map((id) => catalogo.porId(id).imagem).toList();
  int get restantes => _monte.length - cartaAtualIndex;
  List<String> obterTodasCartas() => cartas;
  bool get jogoFinalizado => cartaAtualIndex >= _monte.length;
  String get cartaAtual =>
      jogoFinalizado ? '' : catalogo.porId(_monte[cartaAtualIndex]).imagem;

  void trocarBaralho(String novoBaralho) {
    if (novoBaralho == baralhoAtual) return;
    if (!catalogo.baralhos.containsKey(novoBaralho)) {
      throw ArgumentError('Baralho desconhecido.');
    }
    baralhoAtual = novoBaralho;
    selecionarIds(
        catalogo.baralhos[novoBaralho]!.map((carta) => carta.id).toList());
  }

  void atualizarCartasSelecionadas(List<String> imagens) => selecionarIds(
      imagens.map((imagem) => catalogo.porImagem(imagem).id).toList());
  void selecionarIds(List<String> identificadores, {bool embaralhar = true}) {
    if (identificadores.isEmpty) {
      throw ArgumentError('Escolha pelo menos uma carta para a partida.');
    }
    for (final id in identificadores) {
      final carta = catalogo.porId(id);
      if (baralhoAtual == idMistura && !carta.permitidaNaMistura) {
        throw ArgumentError(
            'Carta do Hipoteticamente não permitida na mistura.');
      }
      if (baralhoAtual != idMistura && carta.baralhoId != baralhoAtual) {
        throw ArgumentError('Carta de outro baralho.');
      }
    }
    _selecionadas = identificadores.toSet().toList();
    embaralharCartas(embaralhar: embaralhar);
  }

  void selecionarMistura(List<String> ids, {bool embaralhar = true}) {
    if (ids.isEmpty) throw ArgumentError('Escolha pelo menos uma carta.');
    for (final id in ids) {
      if (!catalogo.porId(id).permitidaNaMistura) {
        throw ArgumentError(
            'Na mistura, use apenas desafios do Hipoteticamente sem coins.');
      }
    }
    baralhoAtual = idMistura;
    selecionarIds(ids, embaralhar: embaralhar);
  }

  void embaralharCartas({bool embaralhar = true}) {
    _monte = List.of(_selecionadas);
    if (embaralhar) _monte.shuffle(aleatorio);
    cartaAtualIndex = 0;
  }

  void proximaCarta() {
    if (!jogoFinalizado) cartaAtualIndex++;
  }

  CartaModel? comprarProximaCarta() =>
      jogoFinalizado ? null : catalogo.porId(_monte[cartaAtualIndex++]);
}
