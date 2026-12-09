import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/theme.dart';
import '../../core/tutorial_pagina.dart';
import '../../models/partida_model.dart';
import '../sorteador/controller/sorteador_provider.dart';
import '../sorteador/presentation/pages/player_selection.dart';
import '../sorteador/presentation/pages/sorteador_page.dart';
import '../sorteador/provider/carta_provider.dart';
import 'mixagem_controller.dart';
import 'selecao_cartas_mixagem.dart';

/// Conteúdo do scaffold de Mixar. O header existente permanece no pai.
class MixagemContent extends StatefulWidget {
  const MixagemContent({super.key});
  @override
  State<MixagemContent> createState() => _MixagemContentState();
}

class _MixagemContentState extends State<MixagemContent> {
  MixagemController? _mix;
  SelecaoBaralho? _editando;
  String? _erro;
  bool _iniciando = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() => _erro = null);
    try {
      CartaProvider catalogo;
      try {
        catalogo = CartaProvider.carregado;
      } on StateError {
        catalogo = await CartaProvider.carregarCartas();
      }
      if (!mounted) return;
      setState(() {
        _mix = MixagemController(catalogo)..addListener(_atualizar);
      });
    } catch (_) {
      if (mounted) {
        setState(() => _erro = 'Não foi possível carregar os baralhos.');
      }
    }
  }

  void _atualizar() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _mix?.removeListener(_atualizar);
    _mix?.dispose();
    super.dispose();
  }

  Future<void> _misturar() async {
    final mix = _mix!;
    if (_iniciando || mix.quantidadeCartas == 0) return;
    final ids = mix.idsMisturados;
    final contemHI = mix.contemHipoteticamente;
    setState(() => _iniciando = true);
    try {
      final resultado = await Navigator.of(context).push<Object>(
          MaterialPageRoute(
              builder: (_) => PlayerSelectionPage(
                  configurarPartida: true,
                  baralhoSelecionado:
                      contemHI ? 'hipoteticamente' : 'mistura')));
      if (!mounted || resultado == null) return;
      final provider = context.read<SorteadorProvider>();
      if (resultado is ConfiguracaoPartida) {
        provider.iniciarMistura(ids, organizacao: resultado);
      } else if (resultado is PreparacaoSemOrdem && !contemHI) {
        provider.iniciarMistura(ids,
            semOrdem: true, jogadores: resultado.jogadores);
      } else {
        return;
      }
      if (!mounted) return;
      await Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const SorteadorPage()));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text('Não foi possível iniciar a mistura. Tente novamente.')));
      }
    } finally {
      if (mounted) setState(() => _iniciando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mix = _mix;
    Widget conteudo;
    if (_erro != null) {
      conteudo = Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(_erro!, textAlign: TextAlign.center),
        TextButton(onPressed: _carregar, child: const Text('Tentar novamente')),
      ]));
    } else if (mix == null) {
      conteudo = const Center(child: CircularProgressIndicator());
    } else if (_editando != null) {
      conteudo = SelecaoCartasMixagem(
          key: ValueKey(_editando!.id),
          baralho: _editando!,
          onConfirmar: (ids) {
            mix.confirmarPersonalizado(_editando!.id, ids);
            setState(() => _editando = null);
          });
    } else {
      final n = mix.quantidadeBaralhos;
      final total = mix.quantidadeCartas;
      conteudo = Column(children: [
        Expanded(
            child: mix.baralhos.isEmpty
                ? const Center(child: Text('Nenhum baralho disponível.'))
                : ListView.separated(
                    key: const ValueKey('lista_para_misturar'),
                    padding: const EdgeInsets.all(16),
                    itemCount: mix.baralhos.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (_, i) => _card(mix.baralhos[i]))),
        Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(
                  '$n ${n == 1 ? 'baralho selecionado' : 'baralhos selecionados'} | $total ${total == 1 ? 'carta' : 'cartas'}',
                  textAlign: TextAlign.center),
              const SizedBox(height: 8),
              SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                      key: const ValueKey('confirmar_mistura'),
                      onPressed: total == 0 || _iniciando ? null : _misturar,
                      child: const Text('Misturar tudo'))),
            ])),
      ]);
    }
    return PopScope<Object?>(
      canPop: _editando == null && !_iniciando,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _editando != null && !_iniciando) {
          setState(() => _editando = null);
        }
      },
      child: TutorialPagina(
        pagina: 'mixar',
        pronto: mix != null && mix.baralhos.isNotEmpty && _editando == null,
        dicas: const [
          (
            alvo: 'lista_para_misturar',
            titulo: 'Monte a mistura',
            texto:
                'Marque os baralhos que deseja juntar. Você pode usar um baralho inteiro ou escolher cartas dele.'
          ),
          (
            alvo: 'confirmar_mistura',
            titulo: 'Jogue com sua mistura',
            texto:
                'Use Misturar tudo para preparar uma partida com as cartas escolhidas.'
          ),
        ],
        child: SafeArea(top: false, child: conteudo),
      ),
    );
  }

  Widget _card(SelecaoBaralho baralho) {
    final completo = baralho.modo == ModoSelecaoBaralho.completo;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: PaletaAplicativo.superficie,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            Row(children: [
              Checkbox(
                  key: ValueKey('mix-check-${baralho.id}'),
                  semanticLabel: 'Incluir ${baralho.nome} na mistura',
                  value: baralho.selecionado,
                  onChanged: _iniciando
                      ? null
                      : (v) => _mix!.incluir(baralho.id, v ?? false)),
              ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(baralho.capa,
                      width: 40,
                      height: 60,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox(
                              width: 40,
                              height: 60,
                              child:
                                  Icon(Icons.image_not_supported_outlined)))),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(baralho.nome,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(baralho.id == 'hipoteticamente'
                        ? '${baralho.cartas.length} desafios sem coins'
                        : '${baralho.cartas.length} cartas'),
                  ])),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                  child: ElevatedButton(
                      key: ValueKey('mix-completo-${baralho.id}'),
                      style: _estiloOpcao(baralho.selecionado, completo),
                      onPressed: _iniciando || baralho.cartas.isEmpty
                          ? null
                          : () => _mix!.usarCompleto(baralho.id),
                      child: const Text('Baralho completo',
                          textAlign: TextAlign.center))),
              const SizedBox(width: 8),
              Expanded(
                  child: ElevatedButton(
                      key: ValueKey('mix-personalizar-${baralho.id}'),
                      style: _estiloOpcao(baralho.selecionado, !completo),
                      onPressed: _iniciando || baralho.cartas.isEmpty
                          ? null
                          : () => setState(() => _editando = baralho),
                      child: const Text('Selecionar cartas',
                          textAlign: TextAlign.center))),
            ]),
          ])),
    );
  }

  ButtonStyle _estiloOpcao(bool incluido, bool modoAtivo) =>
      ElevatedButton.styleFrom(
        backgroundColor:
            !incluido ? Colors.grey.shade300 : const Color(0xFF3E7194),
        foregroundColor: !incluido ? Colors.grey.shade600 : Colors.white,
        disabledBackgroundColor: Colors.grey.shade300,
        disabledForegroundColor: Colors.grey.shade600,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        elevation: incluido ? (modoAtivo ? 3 : 1) : 0,
        shadowColor: PaletaAplicativo.sombra,
      ).copyWith(
          side: WidgetStateProperty.resolveWith((estados) => BorderSide(
              color: !incluido || estados.contains(WidgetState.disabled)
                  ? Colors.grey.shade400
                  : const Color(0xFF8FB3CC),
              width: 1)));
}
