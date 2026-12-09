import 'package:bebaralho/core/theme/theme.dart';
import 'package:material_ui/material_ui.dart';
import '../sorteador/presentation/pages/deck_start_page.dart' show WaveClipper;
import '../mixagem/mixagem_content.dart';

class FerramentaBaralhoPage extends StatelessWidget {
  final String titulo;
  const FerramentaBaralhoPage({super.key, required this.titulo});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: PaletaAplicativo.fundo,
        appBar: titulo == 'Mixar'
            ? PreferredSize(
                preferredSize: const Size.fromHeight(126),
                child: ClipPath(
                  clipper: WaveClipper(),
                  child: AppBar(
                    toolbarHeight: 80,
                    bottom: const PreferredSize(
                      preferredSize: Size.fromHeight(46),
                      child: SizedBox(height: 46),
                    ),
                    leadingWidth: 72,
                    titleSpacing: 0,
                    elevation: 0,
                    scrolledUnderElevation: 0,
                    title: Text(titulo,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: AppTheme.tamanhoTituloCabecalho,
                            fontWeight: FontWeight.bold)),
                    backgroundColor: PaletaAplicativo.cabecalho,
                    foregroundColor: Colors.white,
                    leading: IconButton(
                      tooltip: 'Voltar',
                      icon: const Icon(Icons.arrow_back,
                          color: Colors.white, size: 30),
                      onPressed: () => Navigator.maybePop(context),
                    ),
                  ),
                ),
              )
            : AppBar(
                title: Text(titulo,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: AppTheme.tamanhoTituloCabecalho)),
                backgroundColor: PaletaAplicativo.cabecalho,
                foregroundColor: Colors.white,
              ),
        body: titulo == 'Mixar' ? const MixagemContent() : null,
      );
}
