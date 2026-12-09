import 'package:bebaralho/core/theme/theme.dart';
import 'package:bebaralho/core/tutorial_pagina.dart';
import 'package:material_ui/material_ui.dart';
import 'package:bebaralho/models/player_model.dart';
import 'package:bebaralho/models/partida_model.dart';
import '../../controller/jogadores_controller.dart';
import 'edit_avatar_page.dart';
import '../widgets/dialogo_nome_jogador.dart';
import 'deck_start_page.dart' show WaveClipper;

class PreparacaoSemOrdem {
  PreparacaoSemOrdem(Iterable<Jogador> jogadores)
      : jogadores = List.unmodifiable(jogadores);

  final List<Jogador> jogadores;
}

class PlayerSelectionPage extends StatefulWidget {
  final bool configurarPartida;
  final String? baralhoSelecionado;
  const PlayerSelectionPage(
      {super.key, this.configurarPartida = false, this.baralhoSelecionado});
  @override
  State<PlayerSelectionPage> createState() => _PlayerSelectionPageState();
}

class _PlayerSelectionPageState extends State<PlayerSelectionPage> {
  final _cadastro = JogadoresController();
  List<Jogador> _jogadores = [];
  List<String> _roda = [];
  List<String> _ordem = [];
  String? _primeiro;
  bool _carregando = true;
  bool _salvando = false;
  bool _guiaDaRodaFinalizado = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final jogadores = await _cadastro.carregar();
      final organizacao = await _cadastro.carregarOrganizacao();
      final identificadores = jogadores.map((jogador) => jogador.id).toList();
      List<String> reconciliar(String chave) {
        final salvos = List<String>.from(organizacao[chave] as List? ?? [])
            .where(identificadores.contains)
            .toSet()
            .toList();
        return [
          ...salvos,
          ...identificadores.where((id) => !salvos.contains(id))
        ];
      }

      if (!mounted) return;
      setState(() {
        _jogadores = jogadores;
        _roda = reconciliar('roda');
        _ordem = reconciliar('ordem');
        _primeiro = identificadores.contains(organizacao['primeiro'])
            ? organizacao['primeiro'] as String
            : identificadores.firstOrNull;
        _carregando = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _erro = 'Não foi possível carregar os jogadores.';
          _carregando = false;
        });
      }
    }
  }

  Future<void> _salvar() async {
    try {
      await _cadastro.salvar(_jogadores);
    } catch (_) {
      if (mounted) {
        setState(() => _erro = 'Não foi possível salvar os jogadores.');
      }
    }
  }

  void _adicionar() {
    if (_jogadores.length >= 6) return;
    final jogador = Jogador(
        nome: _jogadores.isEmpty ? 'Eu' : 'Jogador ${_jogadores.length + 1}');
    setState(() {
      _jogadores.add(jogador);
      _roda.add(jogador.id);
      _ordem.add(jogador.id);
      _primeiro ??= jogador.id;
    });
    _salvar();
  }

  void _remover(Jogador jogador) {
    setState(() {
      _jogadores.remove(jogador);
      _roda.remove(jogador.id);
      _ordem.remove(jogador.id);
      if (_primeiro == jogador.id) _primeiro = _ordem.firstOrNull;
    });
    _salvar();
  }

  Future<void> _editarNome(Jogador jogador) async {
    final nome = await pedirNomeJogador(context, nomeInicial: jogador.nome);
    if (!mounted || nome == null) return;
    setState(() {
      final indice = _jogadores.indexWhere((item) => item.id == jogador.id);
      if (indice >= 0) _jogadores[indice] = jogador.copiarCom(nome: nome);
    });
    await _salvar();
  }

  void _editarAvatar(Jogador jogador) {
    showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => EditarAvatarModal(
            jogador: jogador,
            onAvatarSelecionado: (avatar) {
              if (!mounted) return;
              setState(() {
                final indice =
                    _jogadores.indexWhere((item) => item.id == jogador.id);
                if (indice >= 0) {
                  _jogadores[indice] = jogador.copiarCom(avatar: avatar);
                }
              });
              _salvar();
            }));
  }

  void _reordenar(int origem, int destino) {
    if (_salvando) return;
    setState(() {
      final jogador = _ordem.removeAt(origem);
      _ordem.insert(destino, jogador);
      _roda = List.of(_ordem);
      _primeiro = _ordem.firstOrNull;
    });
  }

  Future<void> _confirmar() async {
    if (_salvando || _jogadores.length < 2 || _primeiro == null) return;
    setState(() => _salvando = true);
    final configuracao = ConfiguracaoPartida(
        jogadores: _jogadores,
        roda: _ordem,
        ordem: _ordem,
        primeiroJogador: _ordem.first);
    try {
      await _cadastro.salvar(_jogadores);
      await _cadastro.salvarOrganizacao(configuracao);
      if (mounted) Navigator.pop(context, configuracao);
    } catch (_) {
      if (mounted) {
        setState(() {
          _salvando = false;
          _erro = 'Não foi possível salvar a configuração.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pagina = Scaffold(
      backgroundColor: PaletaAplicativo.fundo,
      bottomNavigationBar: widget.configurarPartida && !_carregando
          ? SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: ElevatedButton(
                key: const ValueKey('comecar_partida'),
                onPressed:
                    _salvando || _jogadores.length < 2 ? null : _confirmar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB74713),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFFDBC3B5),
                  disabledForegroundColor: const Color(0xFF624539),
                  minimumSize: const Size.fromHeight(54),
                  textStyle: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                child: const Text('COMEÇAR'),
              ),
            )
          : null,
      body: Column(children: [
        ClipPath(
          clipper: WaveClipper(),
          child: Container(
            height: 150,
            color: PaletaAplicativo.cabecalho,
            padding: const EdgeInsets.fromLTRB(16, 40, 16, 0),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              IconButton(
                tooltip: 'Voltar',
                icon:
                    const Icon(Icons.arrow_back, color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(context),
              ),
              Expanded(
                  child: Padding(
                padding: const EdgeInsets.only(top: 10, left: 8),
                child: Text(
                    widget.configurarPartida ? 'Preparar a roda' : 'Jogadores',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: AppTheme.tamanhoTituloCabecalho,
                        fontWeight: FontWeight.bold)),
              )),
            ]),
          ),
        ),
        Expanded(
            child: _carregando
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                        const Text('Máximo de 6 jogadores',
                            textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        if (_erro != null)
                          Text(_erro!,
                              style: const TextStyle(color: Colors.red)),
                        ReorderableListView(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          buildDefaultDragHandles: false,
                          onReorderItem: _reordenar,
                          children: [
                            ..._ordem.indexed.map(
                                (item) => ReorderableDelayedDragStartListener(
                                      key: ValueKey(item.$2),
                                      index: item.$1,
                                      enabled: !_salvando,
                                      child: Listener(
                                        behavior: HitTestBehavior.opaque,
                                        child: _cardJogador(
                                            item.$1,
                                            _jogadores.firstWhere((jogador) =>
                                                jogador.id == item.$2)),
                                      ),
                                    )),
                          ],
                        ),
                        if (_jogadores.length < 6)
                          IconButton(
                            key: const ValueKey('adicionar_jogadores'),
                            tooltip: 'Adicionar jogador',
                            onPressed: _adicionar,
                            icon:
                                const Icon(Icons.add_circle_outline, size: 32),
                          ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          key: const ValueKey('sortear_jogadores'),
                          onPressed: _ordem.length < 2 || _salvando
                              ? null
                              : () => setState(() {
                                    _ordem.shuffle();
                                    _roda = List.of(_ordem);
                                    _primeiro = _ordem.first;
                                  }),
                          icon: const Icon(Icons.shuffle),
                          label: const Text('Sortear ordem'),
                        ),
                        if (!widget.configurarPartida) ...[
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: _salvando || _jogadores.length < 2
                                ? null
                                : _confirmar,
                            child: const Text('Salvar organização'),
                          ),
                        ],
                        if (widget.configurarPartida &&
                            widget.baralhoSelecionado != null &&
                            widget.baralhoSelecionado != 'hipoteticamente') ...[
                          const SizedBox(height: 8),
                          TextButton(
                            key: const ValueKey('regra_propria'),
                            onPressed: _salvando
                                ? null
                                : () => Navigator.pop(
                                    context,
                                    PreparacaoSemOrdem(_ordem.map((id) =>
                                        _jogadores.firstWhere(
                                            (jogador) => jogador.id == id)))),
                            child: const Text('Fazer nossa própria regra'),
                          ),
                        ],
                      ])),
      ]),
    );
    return TutorialPagina(
      pagina: 'preparar_roda',
      pronto: widget.configurarPartida && !_carregando,
      aoFinalizar: () => setState(() => _guiaDaRodaFinalizado = true),
      dicas: const [
        (
          alvo: 'adicionar_jogadores',
          titulo: 'Adicione os jogadores',
          texto: 'Use o + para adicionar pessoas à roda.'
        ),
        (
          alvo: 'sortear_jogadores',
          titulo: 'Organize a roda',
          texto: 'Use este botão para sortear a ordem dos jogadores.'
        ),
        (
          alvo: 'regra_propria',
          titulo: 'Jogar sem ordem definida',
          texto:
              'Use esta opção quando o grupo preferir combinar a própria ordem.'
        ),
        (
          alvo: 'comecar_partida',
          titulo: 'Comece a partida',
          texto:
              'Com dois ou mais jogadores, toque em COMEÇAR para abrir a primeira carta.'
        ),
      ],
      child: TutorialPagina(
        pagina: 'controles_jogadores',
        pronto: _guiaDaRodaFinalizado && _jogadores.isNotEmpty,
        dicas: const [
          (
            alvo: 'nome_do_jogador',
            titulo: 'Editar o nome',
            texto: 'Toque no nome do jogador para alterá-lo.',
          ),
          (
            alvo: 'avatar_do_jogador',
            titulo: 'Trocar o avatar',
            texto: 'Toque na bolinha com a foto para escolher outro avatar.',
          ),
          (
            alvo: 'remover_jogador',
            titulo: 'Remover da roda',
            texto: 'Toque no botão de menos (−) para remover o jogador.',
          ),
          (
            alvo: 'arrastar_jogador',
            titulo: 'Mudar a ordem',
            texto:
                'Segure os pontinhos ao lado do botão de menos e arraste o jogador para cima ou para baixo.',
          ),
        ],
        child: pagina,
      ),
    );
  }

  Widget _cardJogador(int indice, Jogador jogador) => Row(children: [
        SizedBox(
            width: 28,
            child: Text('${indice + 1}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold))),
        Expanded(
            child: Card(
          elevation: 0,
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(children: [
              GestureDetector(
                key: indice == 0 ? const ValueKey('avatar_do_jogador') : null,
                onTap: () => _editarAvatar(jogador),
                child:
                    CircleAvatar(backgroundImage: AssetImage(jogador.avatar)),
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: InkWell(
                onTap: () => _editarNome(jogador),
                child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      jogador.nome,
                      key: indice == 0
                          ? const ValueKey('nome_do_jogador')
                          : null,
                    )),
              )),
              Semantics(
                key: indice == 0 ? const ValueKey('arrastar_jogador') : null,
                label: 'Segure e arraste para alterar a ordem',
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(Icons.drag_indicator),
                ),
              ),
              IconButton(
                key: indice == 0 ? const ValueKey('remover_jogador') : null,
                tooltip: 'Remover ${jogador.nome}',
                visualDensity: VisualDensity.compact,
                onPressed: () => _remover(jogador),
                icon: const Icon(Icons.remove_circle_outline, size: 20),
              ),
            ]),
          ),
        )),
      ]);
}
