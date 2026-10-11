import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/debug/icon_gallery_screen.dart';
import 'package:workin/core/widgets/workin_icon.dart';

void main() {
  testWidgets('mostra cada ícone em 24px e 48px, em fundo claro e escuro', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 20000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: IconGalleryScreen()));
    await tester.pump();
    for (final icon in WorkinIcons.values) {
      expect(find.text(icon.name), findsOneWidget);
    }
    // 4 variações por ícone: 24 e 48 px × fundo claro e escuro
    expect(
      find.byType(WorkinIcon),
      findsNWidgets(WorkinIcons.values.length * 4),
    );
  });
}
