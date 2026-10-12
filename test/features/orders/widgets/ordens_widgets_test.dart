import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/constants/app_colors.dart';
import 'package:workin/core/widgets/workin_icon.dart';
import 'package:workin/features/orders/models/order_model.dart';
import 'package:workin/features/orders/widgets/ordens_widgets.dart';
import 'package:workin/features/requests/widgets/solicitacoes_widgets.dart';

OrderModel _os(String status, {DateTime? agendada}) => OrderModel(
  id: 'o',
  codigoOs: 'OS-1',
  status: status,
  valorFinal: 0,
  dataAgendada: agendada,
);

void main() {
  group('statusDaOrdem', () {
    test('agendado mostra dia e hora', () {
      final s = statusDaOrdem(
        _os('AGENDADO', agendada: DateTime(2026, 10, 14, 9)),
      );
      expect(s.texto, 'Agendado · 14/10 às 09:00');
      expect(s.cor, corTextoInfo);
      expect(s.icone, WorkinIcons.agendaConfirmada);
    });

    test('outros status também mostram a data do serviço', () {
      final quando = DateTime(2026, 10, 14, 9, 5);
      expect(
        statusDaOrdem(_os('EM_ANDAMENTO', agendada: quando)).texto,
        'Em andamento · 14/10 às 09:05',
      );
      expect(
        statusDaOrdem(_os('FINALIZADO', agendada: quando)).texto,
        'Finalizado · 14/10 às 09:05',
      );
    });

    test('agendado sem data mostra só o status', () {
      expect(statusDaOrdem(_os('AGENDADO')).texto, 'Agendado');
    });

    test('cores e textos dos demais status', () {
      expect(
        statusDaOrdem(_os('AGUARDANDO_PAGAMENTO')).texto,
        'Aguardando pagamento',
      );
      expect(statusDaOrdem(_os('AGUARDANDO_PAGAMENTO')).cor, corTextoAviso);
      expect(statusDaOrdem(_os('PAGAMENTO_CONFIRMADO')).cor, corTextoSucesso);
      expect(statusDaOrdem(_os('EM_ANDAMENTO')).cor, corTextoAviso);
      expect(statusDaOrdem(_os('FINALIZADO')).cor, corTextoSucesso);
      expect(statusDaOrdem(_os('EM_DISPUTA')).texto, 'Em disputa');
      expect(statusDaOrdem(_os('EM_DISPUTA')).cor, corTextoUrgente);
      expect(statusDaOrdem(_os('CANCELADO')).cor, corTextoUrgente);
      expect(statusDaOrdem(_os('XYZ')).texto, 'XYZ');
      expect(statusDaOrdem(_os('XYZ')).cor, AppColors.textSecondary);
    });
  });

  testWidgets('card de solicitação mostra o rodapé', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CardSolicitacao(
            icone: WorkinIcons.reparos,
            titulo: 'Serviço',
            status: const StatusVisual(
              'Agendado',
              corTextoInfo,
              WorkinIcons.agendaConfirmada,
            ),
            rodape: 'OS-1',
            onTap: () {},
          ),
        ),
      ),
    );
    expect(find.text('OS-1'), findsOneWidget);
  });
}
