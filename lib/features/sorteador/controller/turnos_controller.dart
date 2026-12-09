class TurnosController {
  final List<String> ordem;
  String primeiroJogador;
  String jogadorAtual;
  int sentido = 1;
  int ciclo = 0;
  String? _proximoEscolhido;
  TurnosController({required List<String> ordem, required this.primeiroJogador})
      : ordem = List.of(ordem),
        jogadorAtual = primeiroJogador;
  void inverter() => sentido *= -1;
  void escolherProximo(String jogadorId) {
    if (!ordem.contains(jogadorId)) {
      throw ArgumentError('Jogador fora da partida.');
    }
    _proximoEscolhido = jogadorId;
  }

  void removerJogador(String jogadorId) {
    ordem.remove(jogadorId);
    if (_proximoEscolhido == jogadorId) _proximoEscolhido = null;
    if (primeiroJogador == jogadorId) primeiroJogador = ordem.first;
  }

  String avancarPosicao() {
    final indice = ordem.indexOf(jogadorAtual);
    jogadorAtual =
        _proximoEscolhido ?? ordem[(indice + sentido) % ordem.length];
    _proximoEscolhido = null;
    if (jogadorAtual == primeiroJogador) ciclo++;
    return jogadorAtual;
  }
}
