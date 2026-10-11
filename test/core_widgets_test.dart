import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/constants/app_colors.dart';
import 'package:workin/core/widgets/app_button.dart';
import 'package:workin/core/widgets/app_text_field.dart';
import 'package:workin/core/widgets/star_rating.dart';
import 'package:workin/core/widgets/status_chip.dart';
import 'package:workin/core/widgets/success_animation.dart';
import 'package:workin/core/widgets/workin_icon.dart';

void main() {
  Widget criarApp(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('campo acompanha alteração da propriedade obscureText', (
    tester,
  ) async {
    const chave = ValueKey('campo');
    await tester.pumpWidget(
      criarApp(const AppTextField(key: chave, obscureText: true)),
    );
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).obscureText,
      isTrue,
    );

    await tester.pumpWidget(
      criarApp(const AppTextField(key: chave, obscureText: false)),
    );
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).obscureText,
      isFalse,
    );
  });

  testWidgets('loading outlined usa indicador visível', (tester) async {
    await tester.pumpWidget(
      criarApp(
        const AppButton(label: 'Salvar', outlined: true, isLoading: true),
      ),
    );
    final indicador = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(indicador.color, AppColors.primary);
  });

  testWidgets('urgência inválida não é apresentada como baixa', (tester) async {
    await tester.pumpWidget(criarApp(const UrgencyChip(urgency: 'INVALIDA')));
    expect(find.text('Desconhecida'), findsOneWidget);
    expect(find.text('Baixa'), findsNothing);
  });

  testWidgets('nota fora do limite é normalizada', (tester) async {
    await tester.pumpWidget(
      criarApp(const StarRating(rating: 8, maxStars: 5, showValue: true)),
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is WorkinIcon && w.icon == WorkinIcons.estrelaCheia,
      ),
      findsNWidgets(5),
    );
    expect(find.text('5.0'), findsOneWidget);
  });

  testWidgets('tela de sucesso não contém instruções de mockup', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SuccessScreen(onButton: () {}, onBack: () {}),
      ),
    );
    await tester.pump();

    expect(find.text('Animação · Fluxo'), findsNothing);
    expect(find.textContaining('Tap'), findsNothing);
    expect(find.byType(ElevatedButton), findsOneWidget);
  });
}
