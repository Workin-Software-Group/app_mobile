import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../services/notification_response_parser.dart';

/// Quantidade de notificações não lidas, atualizada a cada 30s enquanto
/// algum sino estiver na tela.
// ponytail: polling; trocar por push (FCM) ou WebSocket se precisar ser instantâneo
final unreadNotificationsProvider = FutureProvider.autoDispose<int>((
  ref,
) async {
  final timer = Timer(const Duration(seconds: 30), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  final res = await ApiClient.dio.get(
    '/notifications',
    queryParameters: {'lida': false, 'limit': 100},
  );
  return parseNotificationList(res.data).length;
});

class NotificationBellIcon extends ConsumerWidget {
  const NotificationBellIcon({super.key, this.color = Colors.white});

  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(unreadNotificationsProvider).valueOrNull ?? 0;
    return Badge(
      isLabelVisible: count > 0,
      backgroundColor: AppColors.error,
      label: Text(count > 99 ? '99+' : '$count'),
      child: Icon(Icons.notifications_outlined, size: 20, color: color),
    );
  }
}
