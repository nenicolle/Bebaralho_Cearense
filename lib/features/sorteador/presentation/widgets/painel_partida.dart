import 'package:bebaralho/core/theme/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:bebaralho/models/carta_model.dart';
import 'package:bebaralho/models/partida_model.dart';
import 'package:bebaralho/models/player_model.dart';
import '../../controller/sorteador_provider.dart';

class PainelPartida extends StatelessWidget {
  final SorteadorProvider provider;
  const PainelPartida({super.key, required this.provider});
  @override
  Widget build(BuildContext context) {
    final estado = provider.estado!;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Flexible(
            child: Text('Vez de ${estado.jogador(estado.jogadorAtual).nome}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600))),
        if (provider.controller.baralhoAtual == 'hipoteticamente') ...[
          const SizedBox(width: 12),
          Text('${estado.coins[estado.jogadorAtual]} coins',
              style: const TextStyle(color: PaletaAplicativo.destaque)),
        ],
      ]),
      if (estado.comprasPendentes > 0 &&
          estado.turnoComprou &&
          estado.cartaResolvida)
        const Text('Compra extra pendente', style: TextStyle(fontSize: 12)),
      if (estado.aguardandoRetorno)
        const Text('Aguardando retorno dos participantes.',
            textAlign: TextAlign.center),
      if (estado.decisaoPendente != null)
        _DecisaoCarta(
            key: ValueKey(estado.decisaoPendente!.id),
            decisao: estado.decisaoPendente!,
            provider: provider),
      for (final efeito in estado.resultadosPendentes)
        Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
              '${estado.jogador(efeito.jogadorId).nome} cumpriu “${efeito.descricao}”?'),
          Wrap(children: [
            TextButton(
                onPressed: () {
                  provider.partida!.confirmarResultadoEfeito(efeito.id, true);
                  provider.atualizarInterface();
                },
                child: const Text('Cumpriu')),
            TextButton(
                onPressed: () {
                  provider.partida!.confirmarResultadoEfeito(efeito.id, false);
                  provider.atualizarInterface();
                },
                child: const Text('Não cumpriu')),
          ]),
        ]),
    ]);
  }

  void abrirEfeitos(BuildContext context) {
    showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (contexto) => SafeArea(
                child: SizedBox(
              height: MediaQuery.sizeOf(contexto).height * 0.65,
              child: Consumer<SorteadorProvider>(builder: (contexto, fonte, _) {
                final estado = fonte.estado!;
                return ListView(padding: const EdgeInsets.all(20), children: [
                  const Text('Efeitos e cartas guardadas',
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  if (estado.efeitos.isEmpty)
                    const ListTile(title: Text('Nenhum efeito ativo.')),
                  for (final efeito in estado.efeitos)
                    ListTile(
                        title: Text(
                            '${estado.jogador(efeito.jogadorId).nome} · ${efeito.descricao}'),
                        subtitle: Text(efeito.tempoRestante != null
                            ? 'Durante o tempo da ação'
                            : efeito.proximaParticipacao
                                ? 'Até pular a próxima vez'
                                : efeito.cicloTermino == null
                                    ? 'Até o fim da partida'
                                    : 'Até a rodada ${efeito.cicloTermino! + 1}')),
                  if (estado.cartasGuardadas.isNotEmpty) const Divider(),
                  for (final guardada in estado.cartasGuardadas)
                    Card(
                        child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      '${estado.jogador(guardada.jogadorId).nome} · ${guardada.carta.nome}'),
                                  Text(guardada.carta.texto),
                                  TextButton(
                                      onPressed: estado.encerrada
                                          ? null
                                          : () {
                                              fonte.partida!.usarCartaGuardada(
                                                  guardada.id);
                                              fonte.atualizarInterface();
                                            },
                                      child: const Text('Usar carta')),
                                  if (guardada.transferivel)
                                    Wrap(
                                        children: estado.jogadores
                                            .where((jogador) =>
                                                jogador.id !=
                                                guardada.jogadorId)
                                            .map((jogador) => TextButton(
                                                onPressed: estado.encerrada
                                                    ? null
                                                    : () {
                                                        fonte.partida!
                                                            .transferirCartaGuardada(
                                                                guardada.id,
                                                                jogador.id);
                                                        fonte
                                                            .atualizarInterface();
                                                      },
                                                child: Text(
                                                    'Presentear ${jogador.nome}')))
                                            .toList()),
                                ]))),
                  if (estado.avisos.isNotEmpty) ...[
                    const Divider(),
                    for (final aviso in estado.avisos)
                      ListTile(title: Text(aviso)),
                  ],
                  // Cronômetros visuais desativados a pedido do usuário.
                  // O controle interno dos afastamentos por tempo permanece ativo.
                  TextButton(
                      onPressed: () => Navigator.pop(contexto),
                      child: const Text('Fechar')),
                ]);
              }),
            )));
  }

  void abrirParticipantes(BuildContext context) {
    showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (contexto) => SafeArea(
                child: SizedBox(
              height: MediaQuery.sizeOf(contexto).height * 0.65,
              child: Consumer<SorteadorProvider>(builder: (contexto, fonte, _) {
                final estado = fonte.estado!;
                final hipoteticamente =
                    fonte.controller.baralhoAtual == 'hipoteticamente';
                return ListView(padding: const EdgeInsets.all(20), children: [
                  const Text('Participantes',
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  for (final jogador in estado.jogadores)
                    ListTile(
                        title: Text(jogador.nome),
                        subtitle: hipoteticamente
                            ? Text('${estado.coins[jogador.id]} coins')
                            : null,
                        trailing: estado.jogadores.length > 2 &&
                                jogador.id != estado.jogadorAtual
                            ? TextButton(
                                onPressed: () {
                                  fonte.partida!.removerJogador(jogador.id);
                                  fonte.atualizarInterface();
                                },
                                child: const Text('Sair'))
                            : null),
                  if (hipoteticamente)
                    const Text(
                        'No Hipoteticamente, novos jogadores entram somente na próxima partida.'),
                  if (!hipoteticamente && estado.jogadores.length < 5)
                    TextButton.icon(
                        onPressed: () async {
                          var nome = '';
                          final escolhido = await showDialog<String>(
                              context: contexto,
                              builder: (janela) => AlertDialog(
                                    title: const Text('Adicionar participante'),
                                    content: TextField(
                                        autofocus: true,
                                        onChanged: (valor) =>
                                            nome = valor.trim(),
                                        decoration: const InputDecoration(
                                            labelText: 'Nome')),
                                    actions: [
                                      TextButton(
                                          onPressed: () =>
                                              Navigator.pop(janela),
                                          child: const Text('Cancelar')),
                                      TextButton(
                                          onPressed: () {
                                            if (nome.isNotEmpty) {
                                              Navigator.pop(janela, nome);
                                            }
                                          },
                                          child: const Text('Adicionar'))
                                    ],
                                  ));
                          if (escolhido == null || !contexto.mounted) return;
                          fonte.partida!.adicionarJogador(Jogador(
                              nome: escolhido,
                              avatar: 'assets/profileImages/1.png'));
                          fonte.atualizarInterface();
                        },
                        icon: const Icon(Icons.person_add_outlined),
                        label: const Text('Adicionar participante')),
                  TextButton(
                      onPressed: () => Navigator.pop(contexto),
                      child: const Text('Fechar')),
                ]);
              }),
            )));
  }
}

class _DecisaoCarta extends StatefulWidget {
  final DecisaoPartida decisao;
  final SorteadorProvider provider;
  const _DecisaoCarta(
      {super.key, required this.decisao, required this.provider});
  @override
  State<_DecisaoCarta> createState() => _DecisaoCartaState();
}

class _DecisaoCartaState extends State<_DecisaoCarta> {
  final Set<String> _selecionados = {};
  @override
  Widget build(BuildContext context) {
    final decisao = widget.decisao;
    final estado = widget.provider.estado!;
    return Card(
        elevation: 0,
        color: PaletaAplicativo.superficie,
        child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(decisao.titulo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              if (decisao.regra.tipo == TipoRegra.resposta)
                Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    children: decisao.regra.opcoes
                        .map((opcao) => ElevatedButton(
                            onPressed: () =>
                                widget.provider.responder(decisao.id, opcao.id),
                            child: Text(opcao.rotulo)))
                        .toList())
              else ...[
                Text(
                    'Escolha ${decisao.regra.marcado('quantidade_variavel') ? 'até ' : ''}${decisao.quantidade} jogador(es)'),
                Wrap(
                    spacing: 8,
                    children: decisao.elegiveis
                        .map((id) => FilterChip(
                            label: Text(estado.jogador(id).nome),
                            selected: _selecionados.contains(id),
                            onSelected: (selecionado) {
                              setState(() {
                                if (!selecionado) {
                                  _selecionados.remove(id);
                                } else if (_selecionados.length <
                                    decisao.quantidade) {
                                  _selecionados.add(id);
                                }
                              });
                            }))
                        .toList()),
                ElevatedButton(
                    onPressed: (decisao.regra.marcado('quantidade_variavel')
                            ? _selecionados.isNotEmpty
                            : _selecionados.length == decisao.quantidade)
                        ? () => widget.provider.escolherJogadores(
                            decisao.id, _selecionados.toList())
                        : null,
                    child: const Text('Confirmar escolha')),
              ],
            ])));
  }
}
