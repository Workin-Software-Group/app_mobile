import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/constants/app_colors.dart';
import 'package:workin/core/widgets/foto_com_selos.dart';
import 'package:workin/core/widgets/workin_icon.dart';

Widget _app(Widget w) => MaterialApp(home: Scaffold(body: Center(child: w)));

void main() {
  testWidgets('sem selo não mostra verificado nem premium', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(const FotoComSelos(nome: 'Ana Souza')));
    expect(find.byType(WorkinIcon), findsNothing);
    expect(find.bySemanticsLabel('Identidade verificada'), findsNothing);
    expect(find.bySemanticsLabel('Assinante premium'), findsNothing);
    expect(_aneis(tester), isEmpty);
    handle.dispose();
  });

  testWidgets('só verificado mostra o selo de identidade', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(const FotoComSelos(nome: 'Ana Souza', verificado: true)),
    );
    expect(_icones(tester), [WorkinIcons.seloVerificado]);
    expect(find.bySemanticsLabel('Identidade verificada'), findsOneWidget);
    expect(find.bySemanticsLabel('Assinante premium'), findsNothing);
    expect(_aneis(tester), isEmpty);
    handle.dispose();
  });

  testWidgets('só premium mostra o anel e o selo dourado', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(const FotoComSelos(nome: 'Ana Souza', premium: true)),
    );
    expect(_icones(tester), [WorkinIcons.premio]);
    expect(find.bySemanticsLabel('Assinante premium'), findsOneWidget);
    expect(find.bySemanticsLabel('Identidade verificada'), findsNothing);
    expect(_aneis(tester), isNotEmpty);
    handle.dispose();
  });

  testWidgets('verificado e premium aparecem juntos', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        const FotoComSelos(nome: 'Ana Souza', verificado: true, premium: true),
      ),
    );
    expect(_icones(tester), containsAll([
      WorkinIcons.seloVerificado,
      WorkinIcons.premio,
    ]));
    expect(find.bySemanticsLabel('Identidade verificada'), findsOneWidget);
    expect(find.bySemanticsLabel('Assinante premium'), findsOneWidget);
    expect(_aneis(tester), isNotEmpty);
    handle.dispose();
  });
}

List<WorkinIcons> _icones(WidgetTester tester) {
  return tester
      .widgetList<WorkinIcon>(find.byType(WorkinIcon))
      .map((icone) => icone.icon)
      .toList();
}

Iterable<DecoratedBox> _aneis(WidgetTester tester) {
  return tester.widgetList<DecoratedBox>(find.byType(DecoratedBox)).where((
    caixa,
  ) {
    final decoracao = caixa.decoration;
    return decoracao is BoxDecoration &&
        decoracao.border?.top.color == AppColors.warning;
  });
}
