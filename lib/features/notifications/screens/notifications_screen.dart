import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../models/notification_model.dart';
import '../services/notification_response_parser.dart';
import '../widgets/notification_bell_icon.dart';

final notificationsProvider =
    FutureProvider.autoDispose<List<NotificationModel>>((ref) async {
      final res = await ApiClient.dio.get(
        '/notifications',
        queryParameters: {'limit': 30},
      );
      return parseNotificationList(
        res.data,
      ).map(NotificationModel.fromJson).toList(growable: false);
    });

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifsAsync = ref.watch(notificationsProvider);
    // A lista mudou (nova, lida ou removida): o sino acompanha.
    ref.listen(notificationsProvider, (_, next) {
      if (next.hasValue) ref.invalidate(unreadNotificationsProvider);
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text(
          'Notificações',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                await ApiClient.dio.patch('/notifications/read-all');
                ref.invalidate(notificationsProvider);
              } catch (_) {
                if (!context.mounted) return;
                _showActionError(context);
              }
            },
            child: const Text(
              'Marcar todas',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: notifsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (_, _) => const Center(
          child: Text('Nao foi possivel carregar as notificacoes.'),
        ),
        data: (notifs) {
          if (notifs.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_off_outlined,
                      size: 38,
                      color: AppColors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Nenhuma notificação',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Você está em dia!',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            );
          }

          final groups = groupNotificationsByDate(notifs, DateTime.now());

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => ref.refresh(notificationsProvider.future),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 100),
              children: [
                if (groups.today.isNotEmpty) ...[
                  _GroupHeader('HOJE'),
                  ...groups.today.map((n) => _NotifTile(notif: n, ref: ref)),
                ],
                if (groups.yesterday.isNotEmpty) ...[
                  _GroupHeader('ONTEM'),
                  ...groups.yesterday.map(
                    (n) => _NotifTile(notif: n, ref: ref),
                  ),
                ],
                if (groups.older.isNotEmpty) ...[
                  _GroupHeader('ANTERIORES'),
                  ...groups.older.map((n) => _NotifTile(notif: n, ref: ref)),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

({
  List<NotificationModel> today,
  List<NotificationModel> yesterday,
  List<NotificationModel> older,
})
groupNotificationsByDate(List<NotificationModel> notifications, DateTime now) {
  final startToday = DateTime(now.year, now.month, now.day);
  final startYesterday = startToday.subtract(const Duration(days: 1));
  final today = <NotificationModel>[];
  final yesterday = <NotificationModel>[];
  final older = <NotificationModel>[];

  for (final notification in notifications) {
    final createdAt = notification.criadoEm?.toLocal();
    if (createdAt == null || createdAt.isBefore(startYesterday)) {
      older.add(notification);
    } else if (createdAt.isBefore(startToday)) {
      yesterday.add(notification);
    } else {
      today.add(notification);
    }
  }
  return (today: today, yesterday: yesterday, older: older);
}

class _GroupHeader extends StatelessWidget {
  final String title;

  const _GroupHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.textTertiary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _NotifTile extends StatelessWidget {
  final NotificationModel notif;
  final WidgetRef ref;

  const _NotifTile({required this.notif, required this.ref});

  @override
  Widget build(BuildContext context) {
    final (icon, iconBg, iconColor) = _iconConfig(notif.tipo);

    return Dismissible(
      key: Key(notif.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        try {
          await ApiClient.dio.delete(
            '/notifications/${Uri.encodeComponent(notif.id)}',
          );
          ref.invalidate(notificationsProvider);
          return true;
        } catch (_) {
          if (context.mounted) _showActionError(context);
          return false;
        }
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: AppColors.error,
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      child: GestureDetector(
        onTap: () async {
          if (!notif.lida) {
            try {
              await ApiClient.dio.patch(
                '/notifications/${Uri.encodeComponent(notif.id)}/read',
              );
              ref.invalidate(notificationsProvider);
            } catch (_) {
              if (context.mounted) _showActionError(context);
            }
          }
          if (!context.mounted) return;
          // Deep link
          _deepLink(context, notif);
        },
        child: Container(
          color: notif.lida
              ? AppColors.surface
              : AppColors.primary.withValues(alpha: 0.03),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ícone circular
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            notif.titulo,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: notif.lida
                                  ? FontWeight.w500
                                  : FontWeight.w700,
                            ),
                          ),
                        ),
                        if (!notif.lida)
                          Container(
                            width: 7,
                            height: 7,
                            margin: const EdgeInsets.only(top: 4, left: 6),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      notif.corpo,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notif.criadoEm != null
                          ? AppFormatters.timeAgo(notif.criadoEm!)
                          : '',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  (IconData, Color, Color) _iconConfig(String tipo) => switch (tipo) {
    'PAGAMENTO_LIBERADO' => (
      Icons.bolt_rounded,
      AppColors.successLight,
      AppColors.success,
    ),
    'NOVA_MENSAGEM' => (
      Icons.chat_bubble_rounded,
      AppColors.infoLight,
      AppColors.info,
    ),
    'NOVA_SOLICITACAO' || 'PROPOSTA_RECEBIDA' || 'CONTRAPROPOSTA' => (
      Icons.bolt_rounded,
      AppColors.primaryLight,
      AppColors.dark,
    ),
    'PROPOSTA_ACEITA' ||
    'PAGAMENTO_RECEBIDO' ||
    'OS_CONCLUIDA' ||
    'DISPUTA_RESOLVIDA' => (
      Icons.check_circle_rounded,
      AppColors.successLight,
      AppColors.success,
    ),
    'PROPOSTA_RECUSADA' || 'SOLICITACAO_CANCELADA' || 'OS_CANCELADA' => (
      Icons.cancel_rounded,
      AppColors.errorLight,
      AppColors.error,
    ),
    'OS_AGENDADA' || 'OS_EM_ANDAMENTO' => (
      Icons.calendar_today_rounded,
      AppColors.infoLight,
      AppColors.info,
    ),
    'NOVA_AVALIACAO' => (
      Icons.star_rounded,
      AppColors.primaryLight,
      AppColors.warning,
    ),
    'KYC_APROVADO' => (
      Icons.verified_user_rounded,
      AppColors.successLight,
      AppColors.success,
    ),
    'KYC_RECUSADO' => (
      Icons.gpp_bad_rounded,
      AppColors.errorLight,
      AppColors.error,
    ),
    'CERTIFICADO_APROVADO' => (
      Icons.workspace_premium_rounded,
      AppColors.successLight,
      AppColors.success,
    ),
    'CERTIFICADO_RECUSADO' => (
      Icons.workspace_premium_outlined,
      AppColors.errorLight,
      AppColors.error,
    ),
    'DISPUTA_ABERTA' => (
      Icons.gavel_rounded,
      AppColors.errorLight,
      AppColors.error,
    ),
    _ => (
      Icons.notifications_rounded,
      AppColors.surfaceVariant,
      AppColors.textSecondary,
    ),
  };

  /// `entidade` é definida pelo backend conforme quem recebe (cliente ou
  /// prestador), então o destino não depende do papel ativo no app.
  void _deepLink(BuildContext context, NotificationModel n) {
    if (n.entidadeId == null) return;
    final id = Uri.encodeComponent(n.entidadeId!);
    switch (n.entidade) {
      case 'ordem_cliente':
        context.push('/client/orders/$id');
      case 'ordem_prestador':
        context.push('/provider/orders/$id');
      case 'solicitacao_cliente':
        context.push('/client/requests/$id');
      case 'solicitacao_prestador':
        context.push('/provider/requests/$id');
      case 'chat_cliente' || 'chat_prestador':
        context.push(
          '/chat/$id',
          extra: {'souPrestador': n.entidade == 'chat_prestador'},
        );
      case 'disputa':
        context.push('/disputes/$id');
      case 'verificacao':
        context.push('/onboarding/kyc');
      case 'certificado':
        context.push('/provider/professional-profile/certificates');
    }
  }
}

void _showActionError(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Nao foi possivel atualizar a notificacao.'),
      backgroundColor: AppColors.error,
    ),
  );
}
