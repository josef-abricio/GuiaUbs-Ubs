import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:guiaubs/Pags_UBS/inicio_ubs.dart';

void main() {
  testWidgets('Fluxo Início -> Agenda -> Cadastro de atendimento', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: InicioUBS()));
    await tester.pumpAndSettle();

    expect(find.text('Agenda'), findsOneWidget);
    await tester.tap(find.text('Agenda'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text('Agendamento'), findsOneWidget);

    final addButton = find.text('ADICIONAR NOVO MÉDICO');
    await tester.ensureVisible(addButton);
    await tester.pumpAndSettle();
    await tester.tap(addButton);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));

    expect(find.text('Cadastro de atendimento'), findsOneWidget);
    expect(find.text('Segunda-feira'), findsOneWidget);
  });
}
