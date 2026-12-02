import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/constants/app_colors.dart';
import 'package:workin/core/widgets/workin_icon.dart';
import 'package:workin/features/discovery/models/provider_model.dart';
import 'package:workin/features/discovery/widgets/provider_horizontal_card.dart';

Widget _app(Widget w) => MaterialApp(
  home: Scaffold(body: Center(child: w)),
);

void main() {
  testWidgets('mostra só a foto e o nome centralizado, sem bloco', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const ProviderHorizontalCard(
          provider: ProviderModel(id: '1', userId: 'u', nome: 'Ana Souza'),
        ),
      ),
    );
    final nome = tester.widget<Text>(find.text('Ana Souza'));
    expect(nome.textAlign, TextAlign.center);
    expect(find.text('Serviço não informado'), findsNothing);
    expect(find.text('Sem avaliações'), findsNothing);
    expect(find.text('Eletricista'), findsNothing);

    final blocosComBorda = tester
        .widgetList<Material>(find.byType(Material))
        .where((material) {
          final shape = material.shape;
          return shape is RoundedRectangleBorder &&
              shape.side.color == AppColors.border;
        });
    expect(blocosComBorda, isEmpty);
  });

  testWidgets('verificado continua no ícone da foto', (tester) async {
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
    expect(find.text('Carlos Lima'), findsOneWidget);
    expect(find.text('4.9 (12)'), findsNothing);
    expect(find.text('Eletricista'), findsNothing);
    final icones = tester
        .widgetList<WorkinIcon>(find.byType(WorkinIcon))
        .map((w) => w.icon);
    expect(icones, contains(WorkinIcons.seloVerificado));
    expect(icones, isNot(contains(WorkinIcons.estrelaCheia)));
    expect(
      find.bySemanticsLabel(RegExp('Identidade verificada')),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('nome longo com fonte grande não estoura o layout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(320, 900),
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(
            body: ProviderHorizontalCard(
              provider: ProviderModel(
                id: '1',
                userId: 'u',
                nome: 'Ana Carolina Souza Fernandes',
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Ana Carolina Souza Fernandes'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
