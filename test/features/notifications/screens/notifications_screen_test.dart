import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/notifications/models/notification_model.dart';
import 'package:workin/features/notifications/screens/notifications_screen.dart';

void main() {
  test('agrupa notificacoes por dia do calendario', () {
    final now = DateTime(2026, 7, 29, 8);
    final notifications = [
      _notification('hoje', DateTime(2026, 7, 29, 0, 1)),
      _notification('ontem', DateTime(2026, 7, 28, 23, 59)),
      _notification('anterior', DateTime(2026, 7, 27, 23, 59)),
      _notification('sem-data', null),
    ];

    final groups = groupNotificationsByDate(notifications, now);

    expect(groups.today.map((item) => item.id), ['hoje']);
    expect(groups.yesterday.map((item) => item.id), ['ontem']);
    expect(groups.older.map((item) => item.id), ['anterior', 'sem-data']);
  });
}

NotificationModel _notification(String id, DateTime? createdAt) =>
    NotificationModel(
      id: id,
      titulo: '',
      corpo: '',
      tipo: '',
      lida: false,
      criadoEm: createdAt,
    );
