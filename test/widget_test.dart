import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_fit_pro/ui/widgets/christmas_auth_layout.dart';
import 'package:smart_fit_pro/ui/widgets/common.dart';

void main() {
  testWidgets('El título y el botón principal se dibujan', (tester) async {
    var pressed = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            const GlowTitle('Inicio de sesión'),
            GradientButton(label: 'Iniciar', onPressed: () => pressed = true),
          ],
        ),
      ),
    ));
    expect(find.text('Inicio de sesión'), findsOneWidget);
    await tester.tap(find.text('Iniciar'));
    expect(pressed, isTrue);
  });
}
