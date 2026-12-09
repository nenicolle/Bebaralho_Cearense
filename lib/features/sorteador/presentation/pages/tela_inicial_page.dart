import 'dart:async';

import 'package:bebaralho/core/theme/theme.dart';
import 'package:bebaralho/features/home/home_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:video_player/video_player.dart';

class TelaInicialPage extends StatefulWidget {
  const TelaInicialPage({super.key});

  @override
  State<TelaInicialPage> createState() => _TelaInicialPageState();
}

class _TelaInicialPageState extends State<TelaInicialPage> {
  final _video = VideoPlayerController.asset('assets/videos/opening-video.mp4');
  late final Future<PackageInfo> _pacote;
  bool _abrindoInicio = false;

  @override
  void initState() {
    super.initState();
    _pacote = PackageInfo.fromPlatform();
    _video.addListener(_acompanharVideo);
    unawaited(_reproduzirAbertura());
  }

  Future<void> _reproduzirAbertura() async {
    const limite = Duration(seconds: 8);
    try {
      await _video.initialize().timeout(limite);
      if (!mounted || _abrindoInicio) return;
      await _video.setVolume(0);
      if (!mounted || _abrindoInicio) return;
      setState(() {});
      await _video.play().timeout(limite);
    } catch (erro) {
      if (!mounted || _abrindoInicio) return;
      debugPrint('Erro no vídeo de abertura: $erro');
      _abrirInicio();
    }
  }

  void _acompanharVideo() {
    if (_video.value.isCompleted || _video.value.hasError) {
      _abrirInicio();
    }
  }

  void _abrirInicio() {
    if (!mounted || _abrindoInicio) return;
    _abrindoInicio = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const HomePage()),
    );
  }

  @override
  void dispose() {
    _video.removeListener(_acompanharVideo);
    unawaited(_video.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PaletaAplicativo.fundo,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_video.value.isInitialized)
            Transform.translate(
              offset: const Offset(-15, 0),
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _video.value.size.width,
                  height: _video.value.size.height,
                  child: VideoPlayer(_video),
                ),
              ),
            )
          else
            const Center(child: CircularProgressIndicator()),
          SafeArea(
            minimum: const EdgeInsets.fromLTRB(16, 10, 0, 0),
            child: Align(
              alignment: Alignment.topLeft,
              child: FutureBuilder<PackageInfo>(
                future: _pacote,
                builder: (context, snapshot) {
                  final pacote = snapshot.data;
                  if (pacote == null) return const SizedBox.shrink();
                  return Text(
                    'ver. ${pacote.version}',
                    style: const TextStyle(
                      color: PaletaAplicativo.branco,
                      fontSize: 14,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
