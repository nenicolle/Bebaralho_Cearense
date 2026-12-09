import 'package:bebaralho/models/partida_model.dart';

class EfeitosController {
  bool estaImune(EstadoPartida estado, String jogadorId) => estado.efeitos
      .any((efeito) => efeito.jogadorId == jogadorId && efeito.imune);
  bool estaAfastado(EstadoPartida estado, String jogadorId) => estado.efeitos
      .any((efeito) => efeito.jogadorId == jogadorId && efeito.afastamento);
  List<EfeitoPartida> expirar(EstadoPartida estado, int ciclo,
      {String? participante}) {
    final expirados = estado.efeitos
        .where((efeito) =>
            efeito.tempoRestante != null &&
                efeito.tempoRestante! <= Duration.zero ||
            !efeito.proximaParticipacao &&
                efeito.cicloTermino != null &&
                ciclo >= efeito.cicloTermino! &&
                (!efeito.afastamento || efeito.jogadorId == participante))
        .toList();
    estado.efeitos.removeWhere(expirados.contains);
    estado.resultadosPendentes
        .addAll(expirados.where((efeito) => efeito.recompensa > 0));
    return expirados;
  }

  void transcorrer(EstadoPartida estado, Duration intervalo) {
    for (final efeito in estado.efeitos) {
      if (efeito.tempoRestante != null) {
        efeito.tempoRestante = efeito.tempoRestante! - intervalo;
      }
    }
  }
}
