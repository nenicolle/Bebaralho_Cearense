import 'package:bebaralho/core/theme/theme.dart';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:bebaralho/models/player_model.dart';
import 'package:bebaralho/models/partida_model.dart';
import '../../controller/jogadores_controller.dart';
import 'edit_avatar_page.dart';

class PlayerSelectionPage extends StatefulWidget {
  final bool configurarPartida;
  const PlayerSelectionPage({super.key, this.configurarPartida = false});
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
    if (_jogadores.length >= 5) return;
    final jogador = Jogador(
        nome: _jogadores.isEmpty ? 'Eu' : 'Jogador ${_jogadores.length + 1}',
        avatar: 'assets/profileImages/${_jogadores.length + 1}.png');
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
    var nomeEditado = jogador.nome;
    final nome = await showDialog<String>(
        context: context,
        builder: (contexto) => AlertDialog(
              title: const Text('Editar nome'),
              content: TextFormField(
                  initialValue: jogador.nome,
                  autofocus: true,
                  onChanged: (valor) => nomeEditado = valor.trim()),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(contexto),
                    child: const Text('Cancelar')),
                TextButton(
                    onPressed: () => Navigator.pop(contexto, nomeEditado),
                    child: const Text('Salvar'))
              ],
            ));
    if (!mounted || nome == null || nome.isEmpty) return;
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

  void _mover(List<String> lista, int indice, int deslocamento) {
    final destino = indice + deslocamento;
    if (destino < 0 || destino >= lista.length) return;
    setState(() {
      final jogador = lista.removeAt(indice);
      lista.insert(destino, jogador);
    });
  }

  Future<void> _confirmar() async {
    if (_salvando || _jogadores.length < 2 || _primeiro == null) return;
    setState(() => _salvando = true);
    final configuracao = ConfiguracaoPartida(
        jogadores: _jogadores,
        roda: _roda,
        ordem: _ordem,
        primeiroJogador: _primeiro!);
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
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: PaletaAplicativo.fundo,
        appBar: AppBar(
            title: Text(
                widget.configurarPartida ? 'Preparar a roda' : 'Jogadores')),
        body: _carregando
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(16), children: [
                const Text(
                    'De 2 a 5 jogadores. Toque no nome ou avatar para editar.'),
                if (_erro != null)
                  Text(_erro!, style: const TextStyle(color: Colors.red)),
                ..._jogadores.map((jogador) => Card(
                    elevation: 0,
                    color: Colors.white,
                    child: ListTile(
                        leading: GestureDetector(
                            onTap: () => _editarAvatar(jogador),
                            child: CircleAvatar(
                                backgroundImage: AssetImage(jogador.avatar))),
                        title: Text(jogador.nome),
                        onTap: () => _editarNome(jogador),
                        trailing: IconButton(
                            tooltip: 'Remover ${jogador.nome}',
                            onPressed: () => _remover(jogador),
                            icon: const Icon(Icons.remove_circle_outline))))),
                if (_jogadores.length < 5)
                  TextButton.icon(
                      onPressed: _adicionar,
                      icon: const Icon(Icons.add),
                      label: const Text('Adicionar jogador')),
                if (_jogadores.length >= 5)
                  const Text('Máximo de cinco jogadores.'),
                const SizedBox(height: 20),
                _listaOrganizada('Assentos na roda · sentido horário', _roda),
                const SizedBox(height: 16),
                _listaOrganizada('Ordem dos turnos', _ordem),
                TextButton.icon(
                    onPressed: _ordem.length < 2
                        ? null
                        : () => setState(() => _ordem.shuffle()),
                    icon: const Icon(Icons.shuffle),
                    label: const Text('Sortear ordem dos turnos')),
                if (_jogadores.isNotEmpty)
                  DropdownButtonFormField<String>(
                      key: ValueKey(_primeiro),
                      initialValue: _primeiro,
                      decoration:
                          const InputDecoration(labelText: 'Primeiro jogador'),
                      items: _jogadores
                          .map((jogador) => DropdownMenuItem(
                              value: jogador.id, child: Text(jogador.nome)))
                          .toList(),
                      onChanged: (identificador) =>
                          setState(() => _primeiro = identificador)),
                TextButton.icon(
                    onPressed: _jogadores.length < 2
                        ? null
                        : () => setState(() => _primeiro =
                            _jogadores[Random().nextInt(_jogadores.length)].id),
                    icon: const Icon(Icons.casino_outlined),
                    label: const Text('Sortear primeiro jogador')),
              ]),
        bottomNavigationBar: SafeArea(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton(
                    onPressed: _carregando || _salvando || _jogadores.length < 2
                        ? null
                        : _confirmar,
                    child: Text(widget.configurarPartida
                        ? 'Usar esta roda'
                        : 'Salvar organização')))),
      );
  Widget _listaOrganizada(String titulo, List<String> lista) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold)),
        ...lista.indexed.map((item) => Row(children: [
              Expanded(
                  child: Text(
                      '${item.$1 + 1}. ${_jogadores.firstWhere((jogador) => jogador.id == item.$2).nome}')),
              IconButton(
                  tooltip: 'Subir em $titulo',
                  onPressed:
                      item.$1 == 0 ? null : () => _mover(lista, item.$1, -1),
                  icon: const Icon(Icons.arrow_upward, size: 18)),
              IconButton(
                  tooltip: 'Descer em $titulo',
                  onPressed: item.$1 == lista.length - 1
                      ? null
                      : () => _mover(lista, item.$1, 1),
                  icon: const Icon(Icons.arrow_downward, size: 18)),
            ])),
      ]);
}
