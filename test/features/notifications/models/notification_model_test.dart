import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/notifications/models/notification_model.dart';

void main() {
  group('NotificationModel.fromJson', () {
    test('normaliza tipos recebidos da API', () {
      final notification = NotificationModel.fromJson({
        'id': 42,
        'titulo': '  Nova proposta  ',
        'corpo': 123,
        'tipo': 'PROPOSTA_ACEITA',
        'lida': 1,
        'entidade_id': 99,
        'criado_em': '2026-07-29T10:00:00Z',
      });

      expect(notification.id, '42');
      expect(notification.titulo, 'Nova proposta');
      expect(notification.corpo, '123');
      expect(notification.lida, isTrue);
      expect(notification.entidadeId, '99');
      expect(notification.criadoEm, DateTime.utc(2026, 7, 29, 10));
    });

    test('usa valores seguros para dados invalidos', () {
      final notification = NotificationModel.fromJson({
        'lida': 'invalida',
        'criado_em': 123,
        'entidade_id': '  ',
      });

      expect(notification.id, isEmpty);
      expect(notification.lida, isFalse);
      expect(notification.entidadeId, isNull);
      expect(notification.criadoEm, isNull);
    });
  });
}
