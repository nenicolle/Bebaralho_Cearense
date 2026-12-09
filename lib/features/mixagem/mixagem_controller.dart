import 'package:flutter/foundation.dart';
import '../../models/carta_model.dart';
import '../sorteador/provider/carta_provider.dart';

enum ModoSelecaoBaralho { completo, personalizado }

class SelecaoBaralho {
  final String id;
  final List<CartaModel> cartas;
  bool _selecionado = false;
  ModoSelecaoBaralho _modo = ModoSelecaoBaralho.completo;
  Set<String> _personalizadas = {};

  SelecaoBaralho(this.id, this.cartas);
  bool get selecionado => _selecionado;
  ModoSelecaoBaralho get modo => _modo;
  String get nome => switch (id) {
        'bebaralho-cearense' => 'Bebaralho Cearense',
        'bebaralho-br' => 'Bebaralho Brasil',
        'hipoteticamente' => 'Hipoteticamente',
        _ => id,
      };
  String get capa => 'assets/capa-$id.png';
  List<String> get idsIncluidos => List.unmodifiable(cartas
      .where((c) =>
          _modo == ModoSelecaoBaralho.completo ||
          _personalizadas.contains(c.id))
      .map((c) => c.id));
  Set<String> get rascunhoInicial =>
      _modo == ModoSelecaoBaralho.personalizado || selecionado
          ? idsIncluidos.toSet()
          : <String>{};
}

class MixagemController extends ChangeNotifier {
  final List<SelecaoBaralho> baralhos;
  MixagemController(CartaProvider catalogo)
      : baralhos = List.unmodifiable(catalogo.baralhos.entries.map((e) =>
            SelecaoBaralho(
                e.key,
                List.unmodifiable(
                    e.value.where((c) => c.permitidaNaMistura)))));

  SelecaoBaralho baralho(String id) => baralhos.firstWhere((b) => b.id == id,
      orElse: () => throw ArgumentError('Baralho desconhecido.'));
  List<String> get idsMisturados => baralhos
      .where((b) => b.selecionado)
      .expand((b) => b.idsIncluidos)
      .toSet()
      .toList(growable: false);
  int get quantidadeCartas => idsMisturados.length;
  int get quantidadeBaralhos =>
      baralhos.where((b) => b.selecionado && b.idsIncluidos.isNotEmpty).length;
  bool get contemHipoteticamente => baralhos.any((b) =>
      b.id == 'hipoteticamente' && b.selecionado && b.idsIncluidos.isNotEmpty);

  void incluir(String id, bool incluir) {
    final b = baralho(id);
    if (incluir && b.idsIncluidos.isEmpty) {
      b._modo = ModoSelecaoBaralho.completo;
    }
    b._selecionado = incluir && b.idsIncluidos.isNotEmpty;
    notifyListeners();
  }

  void usarCompleto(String id) {
    final b = baralho(id);
    b._modo = ModoSelecaoBaralho.completo;
    b._personalizadas = {};
    b._selecionado = b.cartas.isNotEmpty;
    notifyListeners();
  }

  void confirmarPersonalizado(String id, Iterable<String> ids) {
    final b = baralho(id);
    final escolha = ids.toSet();
    if (!b.cartas.map((c) => c.id).toSet().containsAll(escolha)) {
      throw ArgumentError('Seleção contém cartas fora do baralho.');
    }
    b._modo = ModoSelecaoBaralho.personalizado;
    b._personalizadas = escolha;
    b._selecionado = escolha.isNotEmpty;
    notifyListeners();
  }
}
