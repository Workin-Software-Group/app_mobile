import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/notifications/services/notification_response_parser.dart';

void main() {
  test('extrai notificacoes do envelope e ignora itens invalidos', () {
    final notifications = parseNotificationList({
      'data': {
        'notifications': [
          {'id': 1},
          null,
          'invalida',
        ],
      },
    });

    expect(notifications, hasLength(1));
    expect(notifications.single['id'], 1);
  });

  test('aceita lista direta', () {
    final notifications = parseNotificationList([
      {'id': 1},
    ]);

    expect(notifications, hasLength(1));
  });

  test('rejeita resposta sem lista', () {
    expect(() => parseNotificationList({'data': {}}), throwsFormatException);
  });
}
