import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';

class NotificationModel {
  final String id;
  final String titulo;
  final String corpo;
  final String tipo;
  final bool lida;
  final String? entidadeId;
  final DateTime? criadoEm;

  const NotificationModel({
    required this.id,
    required this.titulo,
    required this.corpo,
    required this.tipo,
    required this.lida,
    this.entidadeId,
    this.criadoEm,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) => NotificationModel(
    id: json['id'] ?? '',
    titulo: json['titulo'] ?? '',
    corpo: json['corpo'] ?? '',
    tipo: json['tipo'] ?? '',
    lida: json['lida'] ?? false,
    entidadeId: json['entidade_id'],
    criadoEm: json['criado_em'] != null ? DateTime.tryParse(json['criado_em']) : null,
  );
}

final notificationsProvider = FutureProvider<List<NotificationModel>>((ref) async {
  final res = await ApiClient.dio.get('/notifications', queryParameters: {'limit': 30});
  final data = res.data['data'] ?? res.data;
  final list = data['notifications'] ?? data;
  return (list as List<dynamic>).map((e) => NotificationModel.fromJson(e as Map<String, dynamic>)).toList();
});

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifsAsync = ref.watch(notificationsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text('Notificações', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        actions: [
          TextButton(
            onPressed: () async {
              await ApiClient.dio.patch('/notifications/read-all');
              ref.invalidate(notificationsProvider);
            },
            child: const Text('Marcar todas', style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w500)),
          ),
        ],
        bottom: const PreferredSize(preferredSize: Size.fromHeight(1), child: Divider(height: 1)),
      ),
      body: notifsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(child: Text('Erro: $e')),
        data: (notifs) {
          if (notifs.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(color: AppColors.surfaceVariant, shape: BoxShape.circle),
                    child: const Icon(Icons.notifications_off_outlined, size: 38, color: AppColors.textTertiary),
                  ),
                  const SizedBox(height: 16),
                  const Text('Nenhuma notificação', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  const Text('Você está em dia!', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                ],
              ),
            );
          }

          // Agrupa por dia
          final today = notifs.where((n) => n.criadoEm != null && DateTime.now().difference(n.criadoEm!).inHours < 24).toList();
          final yesterday = notifs.where((n) => n.criadoEm != null && DateTime.now().difference(n.criadoEm!).inHours >= 24 && DateTime.now().difference(n.criadoEm!).inHours < 48).toList();
          final older = notifs.where((n) => n.criadoEm == null || DateTime.now().difference(n.criadoEm!).inHours >= 48).toList();

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => ref.refresh(notificationsProvider.future),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 100),
              children: [
                if (today.isNotEmpty) ...[
                  _GroupHeader('HOJE'),
                  ...today.map((n) => _NotifTile(notif: n, ref: ref)),
                ],
                if (yesterday.isNotEmpty) ...[
                  _GroupHeader('ONTEM'),
                  ...yesterday.map((n) => _NotifTile(notif: n, ref: ref)),
                ],
                if (older.isNotEmpty) ...[
                  _GroupHeader('ANTERIORES'),
                  ...older.map((n) => _NotifTile(notif: n, ref: ref)),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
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
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textTertiary, letterSpacing: 0.8),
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
      onDismissed: (_) async {
        await ApiClient.dio.delete('/notifications/${notif.id}');
        ref.invalidate(notificationsProvider);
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
            await ApiClient.dio.patch('/notifications/${notif.id}/read');
            ref.invalidate(notificationsProvider);
          }
          if (!context.mounted) return;
          // Deep link
          _deepLink(context, notif);
        },
        child: Container(
          color: notif.lida ? AppColors.surface : AppColors.primary.withValues(alpha: 0.03),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ícone circular
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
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
                              fontWeight: notif.lida ? FontWeight.w500 : FontWeight.w700,
                            ),
                          ),
                        ),
                        if (!notif.lida)
                          Container(
                            width: 7, height: 7,
                            margin: const EdgeInsets.only(top: 4, left: 6),
                            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      notif.corpo,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notif.criadoEm != null ? AppFormatters.timeAgo(notif.criadoEm!) : '',
                      style: const TextStyle(fontSize: 11, color: AppColors.textTertiary),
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
    'PAGAMENTO_LIBERADO' => (Icons.bolt_rounded, AppColors.successLight, AppColors.success),
    'NOVA_MENSAGEM' => (Icons.chat_bubble_rounded, AppColors.infoLight, AppColors.info),
    'NOVA_SOLICITACAO' || 'NOVA_SOLICITACAO_COMPATIVEL' => (Icons.bolt_rounded, AppColors.primaryLight, AppColors.dark),
    'PROPOSTA_ACEITA' => (Icons.check_circle_rounded, AppColors.successLight, AppColors.success),
    'AVALIACAO_RECEBIDA' => (Icons.star_rounded, AppColors.primaryLight, AppColors.warning),
    'KYC_APROVADO' => (Icons.verified_user_rounded, AppColors.successLight, AppColors.success),
    'KYC_RECUSADO' => (Icons.gpp_bad_rounded, AppColors.errorLight, AppColors.error),
    'LEMBRETE_SERVICO' => (Icons.calendar_today_rounded, AppColors.infoLight, AppColors.info),
    'DISPUTA_ABERTA' => (Icons.gavel_rounded, AppColors.errorLight, AppColors.error),
    _ => (Icons.notifications_rounded, AppColors.surfaceVariant, AppColors.textSecondary),
  };

  void _deepLink(BuildContext context, NotificationModel n) {
    if (n.entidadeId == null) return;
    switch (n.tipo) {
      case 'NOVA_MENSAGEM':
        context.push('/chat/${n.entidadeId}', extra: {'otherName': 'Usuário', 'codigoOs': ''});
      case 'PAGAMENTO_LIBERADO':
      case 'PROPOSTA_ACEITA':
        context.push('/provider/orders/${n.entidadeId}');
      case 'AVALIACAO_RECEBIDA':
        context.push('/provider/orders/${n.entidadeId}');
      case 'KYC_APROVADO':
      case 'KYC_RECUSADO':
        context.push('/onboarding/kyc');
    }
  }
}
