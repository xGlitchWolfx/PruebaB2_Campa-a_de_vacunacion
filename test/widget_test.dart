import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vacunacion_canina_felina/main.dart';

void main() {
  testWidgets('muestra login de vacunacion', (WidgetTester tester) async {
    late LocalRepository repository;
    await tester.runAsync(() async {
      repository = LocalRepository();
      await repository.load();
    });
    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(repository: repository)),
    );

    expect(find.text('Campaña de Vacunación'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });
}
