import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/widgets/voice_input_button.dart';

import '../../helpers/fake_voice_dictation.dart';

void main() {
  testWidgets('preenche o campo e avisa quando o ditado termina', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    var completed = '';
    final dictation = FakeVoiceDictation(
      partialText: 'Preciso de um',
      finalText: 'Preciso de um eletricista',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VoiceInputButton(
            controller: controller,
            dictation: dictation,
            onCompleted: (text) => completed = text,
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Ditar busca'));
    await tester.pump();

    expect(controller.text, 'Preciso de um eletricista');
    expect(completed, 'Preciso de um eletricista');
  });

  testWidgets('aceita tooltip customizado no ditado da solicitacao', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VoiceInputButton(
            controller: controller,
            dictation: FakeVoiceDictation(completeImmediately: false),
            tooltip: 'Ditar pedido',
          ),
        ),
      ),
    );

    expect(find.byTooltip('Ditar pedido'), findsOneWidget);
  });

  testWidgets('acrescenta o ditado ao texto que já estava no campo', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'Instalar chuveiro.');
    addTearDown(controller.dispose);
    final dictation = FakeVoiceDictation(
      finalText: 'Precisa de escada e disjuntor',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VoiceInputButton(
            controller: controller,
            dictation: dictation,
            append: true,
            tooltip: 'Ditar descrição',
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Ditar descrição'));
    await tester.pump();

    expect(
      controller.text,
      'Instalar chuveiro. Precisa de escada e disjuntor',
    );
  });

  testWidgets('mostra erro quando o ditado falha', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final dictation = FakeVoiceDictation(
      error: 'Permita o microfone para ditar a busca.',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VoiceInputButton(controller: controller, dictation: dictation),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Ditar busca'));
    await tester.pump();

    expect(
      find.text('Permita o microfone para ditar a busca.'),
      findsOneWidget,
    );
    expect(controller.text, isEmpty);
  });
}
