import 'package:bebaralho/core/theme/theme.dart';
// editar_avatar_modal.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:bebaralho/models/player_model.dart';

class EditarAvatarModal extends StatefulWidget {
  final Jogador jogador;
  final void Function(String avatarSelecionado) onAvatarSelecionado;

  const EditarAvatarModal({
    super.key,
    required this.jogador,
    required this.onAvatarSelecionado,
  });

  @override
  State<EditarAvatarModal> createState() => _EditarAvatarModalState();
}

class _EditarAvatarModalState extends State<EditarAvatarModal> {
  late final Future<List<String>> _avatares = _carregarAvatares();

  Future<List<String>> _carregarAvatares() async {
    final manifesto = await AssetManifest.loadFromAssetBundle(rootBundle);
    final avatares = manifesto
        .listAssets()
        .where((caminho) =>
            caminho.startsWith('assets/profileImages/') &&
            RegExp(r'\.(png|jpe?g|webp)$', caseSensitive: false)
                .hasMatch(caminho))
        .toList();
    avatares.sort((a, b) {
      final numeroA = int.tryParse(a.split('/').last.split('.').first);
      final numeroB = int.tryParse(b.split('/').last.split('.').first);
      if (numeroA != null && numeroB != null) return numeroA.compareTo(numeroB);
      return a.compareTo(b);
    });
    return avatares;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 60),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Text(
                'Escolha seu avatar, ${widget.jogador.nome}',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 20),
              Flexible(
                  child: FutureBuilder<List<String>>(
                future: _avatares,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Text('Não foi possível carregar os avatares.');
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final avatarList = snapshot.data!;
                  return GridView.builder(
                    shrinkWrap: true,
                    itemCount: avatarList.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                    ),
                    itemBuilder: (context, index) {
                      final avatar = avatarList[index];
                      return GestureDetector(
                        onTap: () {
                          widget.onAvatarSelecionado(avatar);
                          Navigator.pop(context);
                        },
                        child: CircleAvatar(
                          radius: 40,
                          backgroundImage: AssetImage(avatar),
                          backgroundColor: PaletaAplicativo.superficie,
                        ),
                      );
                    },
                  );
                },
              )),
            ],
          ),
          Positioned(
            right: 0,
            top: 0,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: const Icon(Icons.close, size: 24),
            ),
          ),
        ],
      ),
    );
  }
}
