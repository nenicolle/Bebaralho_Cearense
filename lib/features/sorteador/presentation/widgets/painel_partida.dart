import 'package:bebaralho/core/theme/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:bebaralho/models/carta_model.dart';
import 'package:bebaralho/models/partida_model.dart';
import 'package:bebaralho/models/player_model.dart';
import '../../controller/sorteador_provider.dart';
import '../pages/edit_avatar_page.dart';
import 'dialogo_nome_jogador.dart';

class IndicadorTurno extends StatelessWidget {
  final SorteadorProvider provider;
  const IndicadorTurno({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final estado = provider.estado!;
    final jogador = estado.jogador(estado.jogadorAtual);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: PaletaAplicativo.superficie,
          backgroundImage:
              jogador.avatar.isEmpty ? null : AssetImage(jogador.avatar),
          child: jogador.avatar.isEmpty ? const Icon(Icons.person) : null,
        ),
        const SizedBox(height: 4),
        Text('Vez de ${jogador.nome}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        if (provider.usaCoins)
          Text('${estado.coins[estado.jogadorAtual]} coins',
              style: const TextStyle(color: PaletaAplicativo.destaque)),
      ]),
    );
  }
}

class PainelPartida extends StatelessWidget {
  final SorteadorProvider provider;
  const PainelPartida({super.key, required this.provider});
  @override
  Widget build(BuildContext context) {
    final estado = provider.estado!;
    return Column(mainAxisSize: MainAxisSize.min, children: [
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
        backgroundColor: PaletaAplicativo.fundo,
        builder: (contexto) => SafeArea(
                child: SizedBox(
              height: MediaQuery.sizeOf(contexto).height * 0.65,
              child: Consumer<SorteadorProvider>(builder: (contexto, fonte, _) {
                final estado = fonte.estado;
                final hipoteticamente = fonte.usaCoins;
                final lista =
                    ListView(padding: const EdgeInsets.all(20), children: [
                  const Text('Participantes',
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  for (final (indice, jogador) in fonte.participantes.indexed)
                    Row(children: [
                      SizedBox(
                        width: 28,
                        child: Text('${indice + 1}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold)),
                      ),
                      Expanded(
                        child: Card(
                          elevation: 0,
                          color: Colors.white,
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            leading: IconButton(
                              tooltip: 'Editar avatar de ${jogador.nome}',
                              padding: EdgeInsets.zero,
                              icon: CircleAvatar(
                                backgroundImage: AssetImage(
                                    jogador.avatar.isEmpty
                                        ? Jogador.avatarPadrao
                                        : jogador.avatar),
                              ),
                              onPressed: fonte.partidaEncerrada
                                  ? null
                                  : () => showModalBottomSheet<void>(
                                        context: contexto,
                                        isScrollControlled: true,
                                        backgroundColor: Colors.transparent,
                                        builder: (_) => EditarAvatarModal(
                                          jogador: jogador,
                                          onAvatarSelecionado: (avatar) {
                                            if (!contexto.mounted) return;
                                            fonte.editarParticipante(jogador.id,
                                                avatar: avatar);
                                          },
                                        ),
                                      ),
                            ),
                            title: Text(jogador.nome),
                            subtitle: hipoteticamente
                                ? Text(
                                    '${estado?.coins[jogador.id] ?? 0} coins')
                                : null,
                            onTap: fonte.partidaEncerrada
                                ? null
                                : () async {
                                    final nome = await pedirNomeJogador(
                                      contexto,
                                      nomeInicial: jogador.nome,
                                    );
                                    if (nome != null && contexto.mounted) {
                                      fonte.editarParticipante(jogador.id,
                                          nome: nome);
                                    }
                                  },
                            trailing: fonte.podeRemoverParticipante(jogador.id)
                                ? IconButton(
                                    tooltip: 'Remover ${jogador.nome}',
                                    icon: const Icon(
                                        Icons.remove_circle_outline,
                                        size: 20),
                                    onPressed: () =>
                                        fonte.removerParticipante(jogador.id),
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ]),
                ]);
                return Column(children: [
                  Expanded(child: lista),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(children: [
                      if (hipoteticamente)
                        const Text(
                            'No Hipoteticamente, novos jogadores entram somente na próxima partida.'),
                      if (!hipoteticamente && fonte.participantes.length >= 6)
                        const Text('Limite de 6 participantes atingido.'),
                      if (fonte.podeAdicionarParticipante)
                        FilledButton.icon(
                          onPressed: () async {
                            final nome = await pedirNomeJogador(contexto,
                                titulo: 'Adicionar participante',
                                acao: 'Adicionar');
                            if (nome != null && contexto.mounted) {
                              fonte.adicionarParticipante(nome);
                            }
                          },
                          icon: const Icon(Icons.add_circle_outline),
                          label: const Text('Adicionar participante'),
                        ),
                      TextButton(
                          onPressed: () => Navigator.pop(contexto),
                          child: const Text('Fechar')),
                    ]),
                  ),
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
  int? _quantidadeEscolhida;

  void _escolherJogador(String id, int quantidade) {
    final selecionados = {..._selecionados, id};
    if (selecionados.length == quantidade) {
      widget.provider
          .escolherJogadores(widget.decisao.id, selecionados.toList());
    } else {
      setState(() => _selecionados.add(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final decisao = widget.decisao;
    final estado = widget.provider.estado!;
    final quantidade =
        decisao.regra.marcado('quantidade_variavel') && decisao.quantidade > 1
            ? _quantidadeEscolhida
            : decisao.quantidade;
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
                if (quantidade == null)
                  const Text('Quantos jogadores?')
                else if (decisao.elegiveis.isNotEmpty)
                  Text(quantidade == 1
                      ? 'Escolha 1 jogador'
                      : 'Escolha $quantidade jogadores'),
                Wrap(spacing: 8, children: [
                  if (quantidade == null)
                    for (var total = 1; total <= decisao.quantidade; total++)
                      ActionChip(
                        label:
                            Text(total == 1 ? '1 jogador' : '$total jogadores'),
                        onPressed: () =>
                            setState(() => _quantidadeEscolhida = total),
                      )
                  else
                    for (final id in decisao.elegiveis)
                      FilterChip(
                        label: Text(estado.jogador(id).nome),
                        selected: _selecionados.contains(id),
                        onSelected: _selecionados.contains(id)
                            ? null
                            : (_) => _escolherJogador(id, quantidade),
                      ),
                  if (decisao.regra.marcado('permitir_beber'))
                    ActionChip(
                      label: const Text('Beber'),
                      onPressed: () =>
                          widget.provider.responder(decisao.id, 'beber'),
                    ),
                ]),
              ],
            ])));
  }
}
