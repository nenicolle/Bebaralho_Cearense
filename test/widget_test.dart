import 'package:bebaralho/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  testWidgets('Exibe a tela inicial e a versão do aplicativo', (tester) async {
    PackageInfo.setMockInitialValues(
      appName: 'Bebaralho Cearense',
      packageName: 'com.example.estudos',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );

    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(find.text('Toque para iniciar'), findsOneWidget);
    expect(find.text('ver. 1.0.0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
