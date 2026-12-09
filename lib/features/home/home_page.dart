import 'package:bebaralho/core/theme/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:bebaralho/features/sorteador/presentation/pages/deck_start_page.dart';
import 'package:bebaralho/features/sorteador/presentation/pages/tela_inicial_page.dart';
import 'package:bebaralho/features/sorteador/presentation/pages/player_selection.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bebaralho/models/player_model.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Jogador? player;

  @override
  void initState() {
    super.initState();
    carregarPlayer();
  }

  Future<void> carregarPlayer() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('jogadores');

    if (data != null) {
      final list = jsonDecode(data) as List;
      final jogadores = list.map((e) => Jogador.fromJson(e)).toList();

      if (jogadores.isNotEmpty) {
        setState(() {
          player = jogadores[0]; // 👈 jogador 1 = eu
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PaletaAplicativo.fundo,
      body: Stack(
        alignment: Alignment.topCenter,
        children: [
          Column(
            children: [
              _buildCustomHeader(context),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(
                      top: 110, left: 24, right: 24, bottom: 24),
                  child: Column(
                    children: [
                      _buildDeckSection(context),
                      const SizedBox(height: 24),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            top: 120,
            child: Column(
              children: [
                if (player != null)
                  Text(
                    player!.nome,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                const SizedBox(height: 8),
                Material(
                  color: Colors.white,
                  elevation: 6,
                  shadowColor: PaletaAplicativo.sombra,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(54),
                    bottom: Radius.circular(24),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PlayerSelectionPage(),
                        ),
                      );

                      if (mounted) carregarPlayer();
                    },
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 6, 6, 12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 94,
                            height: 94,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 4),
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                player?.avatar ?? 'assets/profileImages/1.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'jogadores',
                            style: TextStyle(
                              color: PaletaAplicativo.destaque,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeckSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: PaletaAplicativo.superficie,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildDeckCard(
              context,
              baralho: 'bebaralho-cearense',
              imagem: 'assets/capa-bebaralho-cearense.png',
            ),
            const SizedBox(width: 16),
            _buildDeckCard(
              context,
              baralho: 'hipoteticamente',
              imagem: 'assets/capa-hipoteticamente.png',
            ),
            const SizedBox(width: 16),
            _buildDeckCard(
              context,
              baralho: 'bebaralho-br',
              imagem: 'assets/capa-bebaralho-br.png',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeckCard(BuildContext context,
      {required String baralho, required String imagem}) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => DeckStartPage(baralhoSelecionado: baralho),
          ),
        );
      },
      child: Container(
        width: 90,
        height: 180,
        decoration: BoxDecoration(
          color: PaletaAplicativo.cabecalho,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(
            imagem,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return const Text(
                'Erro ao carregar',
                style: TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCustomHeader(BuildContext context) {
    return ClipPath(
      clipper: WaveClipper(),
      child: Container(
        height: 200,
        color: PaletaAplicativo.cabecalho,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 40, 16, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.exit_to_app,
                    color: Colors.white, size: 30),
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const TelaInicialPage()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height - 80);
    var firstControlPoint = Offset(size.width / 4, size.height);
    var firstEndPoint = Offset(size.width / 2, size.height - 40);
    path.quadraticBezierTo(firstControlPoint.dx, firstControlPoint.dy,
        firstEndPoint.dx, firstEndPoint.dy);
    var secondControlPoint = Offset(size.width * 3 / 4, size.height - 80);
    var secondEndPoint = Offset(size.width, size.height - 120);
    path.quadraticBezierTo(secondControlPoint.dx, secondControlPoint.dy,
        secondEndPoint.dx, secondEndPoint.dy);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) {
    return false;
  }
}
