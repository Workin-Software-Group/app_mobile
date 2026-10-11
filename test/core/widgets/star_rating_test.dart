import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/widgets/star_rating.dart';
import 'package:workin/core/widgets/workin_icon.dart';

List<WorkinIcons> _estrelas(WidgetTester tester) => tester
    .widgetList<WorkinIcon>(find.byType(WorkinIcon))
    .map((w) => w.icon)
    .toList();

Future<void> _render(WidgetTester tester, double nota) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(body: StarRating(rating: nota)),
  ),
);

void main() {
  testWidgets('StarRating usa ícones Workin: 3,5 → 3 cheias, 1 meia, 1 vazia', (
    tester,
  ) async {
    await _render(tester, 3.5);
    expect(_estrelas(tester), [
      WorkinIcons.estrelaCheia,
      WorkinIcons.estrelaCheia,
      WorkinIcons.estrelaCheia,
      WorkinIcons.estrelaMeia,
      WorkinIcons.estrelaVazia,
    ]);
  });

  testWidgets('4,2 → 4 cheias e 1 vazia (abaixo de 0,25 não vira meia)', (
    tester,
  ) async {
    await _render(tester, 4.2);
    expect(_estrelas(tester), [
      ...List.filled(4, WorkinIcons.estrelaCheia),
      WorkinIcons.estrelaVazia,
    ]);
  });
}
