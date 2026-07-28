import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/auth/screens/register_screen.dart';

void main() {
  Widget criarTelaDeTeste() {
    return const ProviderScope(child: MaterialApp(home: RegisterScreen()));
  }

  testWidgets('seleção do tipo de conta aparece antes dos dados pessoais', (
    tester,
  ) async {
    await tester.pumpWidget(criarTelaDeTeste());

    final posicaoSeletor = tester.getTopLeft(
      find.text('COMO VOCÊ QUER USAR O WORKIN?'),
    );
    final posicaoNome = tester.getTopLeft(find.text('NOME COMPLETO'));

    expect(posicaoSeletor.dy, lessThan(posicaoNome.dy));
    expect(find.text('DADOS DA CONTA'), findsOneWidget);
  });

  testWidgets('prestador recebe orientação para completar o perfil', (
    tester,
  ) async {
    await tester.pumpWidget(criarTelaDeTeste());
    await tester.tap(find.text('Quero oferecer serviços'));
    await tester.pumpAndSettle();

    expect(find.text('DADOS INICIAIS DO PRESTADOR'), findsOneWidget);
    expect(
      find.textContaining('localização, área de atendimento'),
      findsOneWidget,
    );
  });

  testWidgets('formulário rejeita dados pessoais inseguros ou inválidos', (
    tester,
  ) async {
    await tester.pumpWidget(criarTelaDeTeste());

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Seu nome'),
      'A1',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'seu@email.com'),
      'email@invalido',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, '(11) 99999-9999'),
      '11111111111',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mínimo 8 caracteres'),
      'senhafraca',
    );

    await tester.ensureVisible(find.text('Criar conta →'));
    await tester.tap(find.text('Criar conta →'));
    await tester.pump();

    expect(
      find.text('O nome deve ter pelo menos 3 caracteres'),
      findsOneWidget,
    );
    expect(find.text('Informe um e-mail válido'), findsOneWidget);
    expect(find.text('Informe um número de celular válido'), findsOneWidget);
    expect(find.text('Inclua pelo menos uma letra maiúscula'), findsOneWidget);
  });
}
