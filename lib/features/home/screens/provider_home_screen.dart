import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../auth/providers/auth_provider.dart';
import '../../chat/screens/chats_list_screen.dart';
import '../../orders/models/order_model.dart';
import '../../requests/models/request_model.dart';
import '../providers/home_provider.dart';

class ProviderHomeScreen extends ConsumerStatefulWidget {
  const ProviderHomeScreen({super.key});

  @override
  ConsumerState<ProviderHomeScreen> createState() => _ProviderHomeScreenState();
}

class _ProviderHomeScreenState extends ConsumerState<ProviderHomeScreen> {
  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'BOM DIA ✨';
    if (h < 18) return 'BOA TARDE ✨';
    return 'BOA NOITE ✨';
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final nome = (user?.nome ?? '').trim();
    final homeAsync = ref.watch(providerHomeProvider);
    final chatsAsync = ref.watch(chatsProvider);
    final totalUnread =
        chatsAsync.valueOrNull?.fold(0, (sum, c) => sum + c.unreadCount) ?? 0;
    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        displacement: 120,
        onRefresh: () => ref.refresh(providerHomeProvider.future),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ══════════════════════════════════════════════════════════
              // DARK HEADER
              // ══════════════════════════════════════════════════════════
              Container(
                decoration: const BoxDecoration(
                  color: Color(0xFF1C0B2E),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(28),
                    bottomRight: Radius.circular(28),
                  ),
                ),
                padding: EdgeInsets.fromLTRB(20, topPad + 20, 20, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Row: avatar + greeting + notif ──────────────
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Tooltip(
                          message: 'Meu perfil',
                          child: GestureDetector(
                            onTap: () => context.push('/profile'),
                            child: AppAvatar(
                              name: nome.isEmpty ? 'Perfil' : nome,
                              imageUrl: user?.fotoPerfil,
                              radius: 26,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Greeting
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _greeting,
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 11,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                nome.isEmpty
                                    ? 'Olá!'
                                    : 'Olá, ${nome.split(' ').first}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  height: 1.1,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Notification badge
                        Tooltip(
                          message: 'Notificações',
                          child: GestureDetector(
                            onTap: () => context.push('/notifications'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.notifications_outlined,
                                size: 20,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ── Stats row ───────────────────────────────────
                    homeAsync.when(
                      loading: () => const SizedBox(height: 70),
                      error: (_, _) => const SizedBox(height: 70),
                      data: (d) => IntrinsicHeight(
                        child: Row(
                          children: [
                            _StatBox(
                              label: 'SERVIÇOS',
                              value: '${d.totalServicos}',
                              sub: d.totalAvaliacoes > 0
                                  ? '${d.totalAvaliacoes} avaliações'
                                  : 'sem avaliações',
                              subColor: AppColors.success,
                            ),
                            const SizedBox(width: 8),
                            _StatBox(
                              label: 'NOTA',
                              value: d.avaliacao > 0
                                  ? d.avaliacao.toStringAsFixed(1)
                                  : '–',
                              valueSuffix: d.avaliacao > 0 ? ' ★' : '',
                              sub: d.totalAvaliacoes > 0
                                  ? '${d.totalAvaliacoes} reviews'
                                  : 'sem reviews',
                              subColor: AppColors.warning,
                            ),
                            const SizedBox(width: 8),
                            _StatBox(
                              label: 'ACEITE',
                              value:
                                  '${(100 - d.taxaCancelamento).clamp(0, 100).toInt()}%',
                              sub: d.tempoRespostaMinutos > 0
                                  ? 'resposta\n·${d.tempoRespostaMinutos}min'
                                  : 'resposta\n·–',
                              subColor: Colors.white38,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              if (homeAsync.hasError)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: _HomeErrorBanner(
                    onRetry: () => ref.invalidate(providerHomeProvider),
                  ),
                ),

              // ══════════════════════════════════════════════════════════
              // QUICK ACTIONS
              // ══════════════════════════════════════════════════════════
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 12,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      _QuickAction(
                        icon: Icons.description_outlined,
                        label: 'Solicitações',
                        badge:
                            (homeAsync.valueOrNull?.openRequests.length ?? 0) >
                                0
                            ? '${homeAsync.valueOrNull!.openRequests.length}'
                            : null,
                        onTap: () => context.go('/provider/requests'),
                      ),
                      _QuickAction(
                        icon: Icons.calendar_today_outlined,
                        label: 'Agenda',
                        onTap: () => context.push('/provider/schedule'),
                      ),
                      _QuickAction(
                        icon: Icons.account_balance_wallet_outlined,
                        label: 'Carteira',
                        onTap: () => context.push('/wallet'),
                      ),
                      _QuickAction(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: 'Chats',
                        badge: totalUnread > 0 ? '$totalUnread' : null,
                        onTap: () => context.push('/provider/messages'),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // ══════════════════════════════════════════════════════════
              // SOLICITAÇÕES COMPATÍVEIS
              // ══════════════════════════════════════════════════════════
              homeAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                      strokeWidth: 2,
                    ),
                  ),
                ),
                error: (_, _) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  child: _HomeNotice(
                    icon: Icons.refresh_rounded,
                    label:
                        'Não foi possível carregar as solicitações. Tentar novamente',
                    onTap: () => ref.invalidate(providerHomeProvider),
                  ),
                ),
                data: (d) {
                  final reqs = d.openRequests;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Section header
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Solicitações em aberto',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${reqs.length}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            TextButton(
                              onPressed: () => context.go('/provider/requests'),
                              child: const Text('Ver todas'),
                            ),
                          ],
                        ),
                      ),
                      if (reqs.isEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                          child: _HomeNotice(
                            icon: Icons.inbox_outlined,
                            label: 'Nenhuma solicitação em aberto no momento',
                            onTap: () => context.go('/provider/requests'),
                          ),
                        )
                      else
                        SizedBox(
                          height: 210,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                            children: reqs
                                .take(6)
                                .map(
                                  (r) => Padding(
                                    padding: const EdgeInsets.only(right: 12),
                                    child: _RequestCard(request: r),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      const SizedBox(height: 20),
                    ],
                  );
                },
              ),

              // ══════════════════════════════════════════════════════════
              // AGENDA DE HOJE
              // ══════════════════════════════════════════════════════════
              homeAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                      strokeWidth: 2,
                    ),
                  ),
                ),
                error: (_, _) => const SizedBox(),
                data: (d) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                const Flexible(
                                  child: Text(
                                    'Agenda de hoje',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (d.todayOrders.isNotEmpty) ...[
                                  const SizedBox(width: 4),
                                  Text(
                                    '· ${d.todayOrders.length}',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => context.push('/provider/schedule'),
                            child: const Text('Ver semana'),
                          ),
                        ],
                      ),
                    ),
                    if (d.todayOrders.isEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE8E8E6)),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.calendar_today_outlined,
                                color: AppColors.textTertiary,
                                size: 20,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Nenhum serviço agendado para hoje',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ...d.todayOrders.map(
                        (o) => Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                          child: _AgendaCard(order: o),
                        ),
                      ),
                  ],
                ),
              ),

              // KYC banner
              homeAsync.when(
                loading: () => const SizedBox(),
                error: (_, _) => const SizedBox(),
                data: (d) => d.kycStatus == 'APROVADO'
                    ? const SizedBox()
                    : _KycBanner(status: d.kycStatus),
              ),

              const SizedBox(height: 120),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Stat box ──────────────────────────────────────────────────────────────────
class _HomeNotice extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _HomeNotice({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: ListTile(
      leading: Icon(icon),
      title: Text(label, style: const TextStyle(fontSize: 13)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    ),
  );
}

// ── Indicadores ───────────────────────────────────────────────────────────
class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final String? valueSuffix;
  final String sub;
  final Color subColor;

  const _StatBox({
    required this.label,
    required this.value,
    this.valueSuffix,
    required this.sub,
    required this.subColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 8,
                color: Colors.white54,
                letterSpacing: 0.4,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 3),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  if (valueSuffix != null)
                    TextSpan(
                      text: valueSuffix,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
            Text(
              sub,
              style: TextStyle(
                fontSize: 10,
                color: subColor,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Quick action ──────────────────────────────────────────────────────────────
class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? badge;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(icon, size: 24, color: AppColors.primary),
                ),
                if (badge != null)
                  Positioned(
                    top: -6,
                    right: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badge!,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Request card ──────────────────────────────────────────────────────────────
class _RequestCard extends StatelessWidget {
  final RequestModel request;

  const _RequestCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final isUrgente = request.urgencia == 'ALTA';
    final clienteName = request.clienteNome ?? 'Cliente';
    final bairro = request.enderecoBairro;
    final categoria = request.categoriaNome;

    return GestureDetector(
      onTap: () =>
          context.push('/provider/requests/${Uri.encodeComponent(request.id)}'),
      child: Container(
        width: 220,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isUrgente
                ? AppColors.error.withValues(alpha: 0.35)
                : const Color(0xFFE8E8E6),
            width: isUrgente ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // URGENTE badge
            if (isUrgente) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.error,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  '✦ URGENTE',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            // Avatar + name
            Row(
              children: [
                AppAvatar(
                  name: clienteName,
                  imageUrl: request.clienteFoto,
                  radius: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SOLICITANTE',
                        style: TextStyle(
                          fontSize: 8,
                          letterSpacing: 0.2,
                          color: AppColors.textTertiary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        clienteName,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (categoria != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.dark,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      categoria,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            // Title
            Text(
              request.titulo,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                height: 1.2,
                color: Color(0xFF1A1A1A),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            // Location
            if (bairro != null)
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 12,
                    color: AppColors.textTertiary,
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    child: Text(
                      bairro,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            const Spacer(),
            // CTA
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Ver detalhes',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Agenda card ───────────────────────────────────────────────────────────────
class _AgendaCard extends StatelessWidget {
  final OrderModel order;
  const _AgendaCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final isEmAndamento = order.status == 'EM_ANDAMENTO';
    final clienteName = order.clienteNome ?? 'Cliente';

    return GestureDetector(
      onTap: () =>
          context.push('/provider/orders/${Uri.encodeComponent(order.id)}'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8E8E6)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          children: [
            // Time
            SizedBox(
              width: 52,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.dataAgendada != null
                        ? AppFormatters.time(order.dataAgendada!)
                        : '--:--',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const Text(
                    '30 min',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.textTertiary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            // Divider
            Container(
              width: 1,
              height: 44,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              color: const Color(0xFFE8E8E6),
            ),
            AppAvatar(
              name: clienteName,
              imageUrl: order.clienteFoto,
              radius: 18,
            ),
            const SizedBox(width: 10),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status pills
                  Row(
                    children: [
                      _Pill(
                        label: isEmAndamento ? 'EM ANDAMENTO' : 'AGENDADO',
                        color: isEmAndamento
                            ? AppColors.primary
                            : AppColors.info,
                      ),
                      if (!isEmAndamento) ...[
                        const SizedBox(width: 6),
                        _Pill(label: 'PRÓXIMO', color: AppColors.warning),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    order.servicoTitulo ?? 'Serviço',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A1A),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '$clienteName${order.enderecoRua != null ? ' · ${order.enderecoRua}' : ''}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textTertiary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;
  const _Pill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: color,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

// ── Home error banner ────────────────────────────────────────────────────────
class _HomeErrorBanner extends StatelessWidget {
  final VoidCallback onRetry;
  const _HomeErrorBanner({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.wifi_off_rounded,
              color: AppColors.error,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Não foi possível carregar tudo',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                Text(
                  'Verifique sua conexão e tente novamente',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onRetry,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.error,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Tentar de novo',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── KYC banner ────────────────────────────────────────────────────────────────
class _KycBanner extends StatelessWidget {
  final String status;
  const _KycBanner({required this.status});

  @override
  Widget build(BuildContext context) {
    final isPendente = status == 'PENDENTE';
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isPendente ? AppColors.warningLight : AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (isPendente ? AppColors.warning : AppColors.primary)
              .withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: (isPendente ? AppColors.warning : AppColors.primary)
                  .withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isPendente
                  ? Icons.hourglass_top_rounded
                  : Icons.verified_user_outlined,
              color: isPendente ? AppColors.warning : AppColors.primary,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPendente
                      ? 'Verificação em análise'
                      : 'Complete sua verificação',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                Text(
                  isPendente
                      ? 'Aprovação em até 2 dias úteis'
                      : 'Envie documentos para receber pagamentos',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (!isPendente)
            GestureDetector(
              onTap: () => context.push('/onboarding/kyc'),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Verificar',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
