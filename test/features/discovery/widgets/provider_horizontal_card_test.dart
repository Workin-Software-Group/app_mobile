import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/widgets/workin_icon.dart';
import 'package:workin/features/discovery/models/provider_model.dart';
import 'package:workin/features/discovery/widgets/provider_horizontal_card.dart';

Widget _app(Widget w) => MaterialApp(
  home: Scaffold(body: Center(child: w)),
);

void main() {
  testWidgets('sem categoria e sem avaliação: textos com acento corretos', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const ProviderHorizontalCard(
          provider: ProviderModel(id: '1', userId: 'u', nome: 'Ana Souza'),
        ),
      ),
    );
    expect(find.text('Serviço não informado'), findsOneWidget);
    expect(find.text('Sem avaliações'), findsOneWidget);
  });

  testWidgets('verificado, nota e categoria com ícones Workin', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        const ProviderHorizontalCard(
          provider: ProviderModel(
            id: '1',
            userId: 'u',
            nome: 'Carlos Lima',
            avaliacao: 4.9,
            totalAvaliacoes: 12,
            isVerificado: true,
            categorias: ['Eletricista'],
          ),
        ),
      ),
    );
    expect(find.text('4.9 (12)'), findsOneWidget);
    expect(find.text('Eletricista'), findsOneWidget);
    final icones = tester
        .widgetList<WorkinIcon>(find.byType(WorkinIcon))
        .map((w) => w.icon);
    expect(
      icones,
      containsAll([WorkinIcons.seloVerificado, WorkinIcons.estrelaCheia]),
    );
    expect(
      find.bySemanticsLabel(RegExp('Prestador verificado')),
      findsOneWidget,
    );
    handle.dispose();
  });
}
