import 'package:material_ui/material_ui.dart';

Future<String?> pedirNomeJogador(
  BuildContext context, {
  String titulo = 'Editar nome',
  String acao = 'Salvar',
  String nomeInicial = '',
}) {
  var nome = nomeInicial.trim();
  return showDialog<String>(
    context: context,
    builder: (janela) {
      void confirmar() {
        if (nome.isNotEmpty) Navigator.pop(janela, nome);
      }

      return AlertDialog(
        title: Text(titulo),
        content: TextFormField(
          initialValue: nomeInicial,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(labelText: 'Nome'),
          onChanged: (valor) => nome = valor.trim(),
          onFieldSubmitted: (_) => confirmar(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(janela),
            child: const Text('Cancelar'),
          ),
          TextButton(onPressed: confirmar, child: Text(acao)),
        ],
      );
    },
  );
}
