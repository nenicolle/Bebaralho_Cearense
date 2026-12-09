import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import './features/sorteador/controller/sorteador_provider.dart';
import 'core/theme/theme.dart';
import 'core/tutorial_pagina.dart';
import 'features/sorteador/provider/carta_provider.dart';
import 'features/sorteador/presentation/pages/tela_inicial_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await CartaProvider.carregarCartas();
  runApp(
    ChangeNotifierProvider(
      create: (_) => SorteadorProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return TutoriaisAtivos(
      child: MaterialApp(
        title: 'Bebaralho Cearense',
        theme: AppTheme.lightTheme,
        themeMode: ThemeMode.light,
        home: const TelaInicialPage(),
      ),
    );
  }
}
