import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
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
  bool _isOnline = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final home = ref.read(providerHomeProvider);
      home.whenData((d) {
        if (mounted) setState(() => _isOnline = d.isAtivo);
      });
    });
  }

  Future<void> _toggleOnline() async {
    if (_isOnline) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Ficar offline?', style: TextStyle(fontWeight: FontWeight.w700)),
          content: const Text('Você deixará de receber novas solicitações.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    try {
      await ApiClient.dio.put('/providers/me', data: {'is_ativo': !_isOnline});
      setState(() => _isOnline = !_isOnline);
    } catch (_) {}
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'BOM DIA ✨';
    if (h < 18) return 'BOA TARDE ✨';
    return 'BOA NOITE ✨';
  }

  String get _dateLabel {
    const wd = ['SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB', 'DOM'];
    const mo = ['JAN', 'FEV', 'MAR', 'ABR', 'MAI', 'JUN', 'JUL', 'AGO', 'SET', 'OUT', 'NOV', 'DEZ'];
    final n = DateTime.now();
    return '${wd[n.weekday - 1]} · ${n.day} ${mo[n.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final homeAsync = ref.watch(providerHomeProvider);
    final chatsAsync = ref.watch(chatsProvider);
    final totalUnread = chatsAsync.valueOrNull?.fold(0, (sum, c) => sum + c.unreadCount) ?? 0;
    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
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
                padding: EdgeInsets.fromLTRB(20, topPad + 16, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Row: avatar + greeting + notif ──────────────
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Avatar circle
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.4), width: 2),
                          ),
                          child: Center(
                            child: Text(
                              _initials(user?.nome ?? 'P'),
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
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
                                '$_dateLabel · $_greeting',
                                style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.5), letterSpacing: 0.2),
                              ),
                              Text(
                                'Olá, ${(user?.nome ?? 'Prestador').split(' ').first}',
                                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white, height: 1.1),
                              ),
                            ],
                          ),
                        ),
                        // Notification badge
                        GestureDetector(
                          onTap: () => context.push('/notifications'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(Icons.notifications_outlined, size: 20, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ── Online toggle card ──────────────────────────
                    GestureDetector(
                      onTap: _toggleOnline,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: _isOnline ? AppColors.primary : Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            // Icon circle
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: _isOnline ? Colors.white.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.06),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 14),
                            // Text
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _isOnline ? 'VOCÊ ESTÁ ONLINE' : 'VOCÊ ESTÁ OFFLINE',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  Text(
                                    _isOnline ? 'Recebendo solicitações na sua área' : 'Ative para receber solicitações',
                                    style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.75)),
                                  ),
                                ],
                              ),
                            ),
                            // Switch
                            Switch(
                              value: _isOnline,
                              onChanged: (_) => _toggleOnline(),
                              activeTrackColor: Colors.white.withValues(alpha: 0.3),
                              activeThumbColor: Colors.white,
                              inactiveThumbColor: Colors.white38,
                              inactiveTrackColor: Colors.white12,
                              trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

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
                              sub: d.totalAvaliacoes > 0 ? '${d.totalAvaliacoes} avaliações' : 'sem avaliações',
                              subColor: AppColors.success,
                            ),
                            const SizedBox(width: 8),
                            _StatBox(
                              label: 'NOTA',
                              value: d.avaliacao > 0 ? d.avaliacao.toStringAsFixed(1) : '–',
                              valueSuffix: d.avaliacao > 0 ? ' ★' : '',
                              sub: d.totalAvaliacoes > 0 ? '${d.totalAvaliacoes} reviews' : 'sem reviews',
                              subColor: AppColors.warning,
                            ),
                            const SizedBox(width: 8),
                            _StatBox(
                              label: 'ACEITE',
                              value: '${(100 - d.taxaCancelamento).clamp(0, 100).toInt()}%',
                              sub: d.tempoRespostaMinutos > 0 ? 'resposta\n·${d.tempoRespostaMinutos}min' : 'resposta\n·–',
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

              // ══════════════════════════════════════════════════════════
              // QUICK ACTIONS
              // ══════════════════════════════════════════════════════════
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 2))],
                  ),
                  child: Row(
                    children: [
                      _QuickAction(icon: Icons.description_outlined, label: 'Solicitações', onTap: () => context.go('/provider/requests')),
                      _QuickAction(icon: Icons.calendar_today_outlined, label: 'Agenda', onTap: () => context.push('/provider/schedule')),
                      _QuickAction(icon: Icons.account_balance_wallet_outlined, label: 'Carteira', onTap: () => context.push('/wallet')),
                      _QuickAction(icon: Icons.chat_bubble_outline_rounded, label: 'Chats', badge: totalUnread > 0 ? '$totalUnread' : null, onTap: () => context.push('/provider/messages')),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // ══════════════════════════════════════════════════════════
              // SOLICITAÇÕES COMPATÍVEIS
              // ══════════════════════════════════════════════════════════
              homeAsync.when(
                loading: () => const SizedBox(),
                error: (_, _) => const SizedBox(),
                data: (d) {
                  final reqs = d.availableRequests;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Section header
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Row(
                          children: [
                            const Text('🔥 ', style: TextStyle(fontSize: 15)),
                            const Text('Solicitações compatíveis', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                            const SizedBox(width: 4),
                            Text(
                              '· ${reqs.isNotEmpty ? reqs.length : 6}',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primary),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: () => context.go('/provider/requests'),
                              child: const Text('Ver todas →', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                            ),
                          ],
                        ),
                      ),
                      // Horizontal scroll
                      SizedBox(
                        height: 210,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                          children: reqs.isNotEmpty
                              ? reqs.map((r) => Padding(
                                  padding: const EdgeInsets.only(right: 12),
                                  child: _RequestCard(request: r),
                                )).toList()
                              : _demoRequests().map((r) => Padding(
                                  padding: const EdgeInsets.only(right: 12),
                                  child: _RequestCard(request: r),
                                )).toList(),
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
                  child: Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2)),
                ),
                error: (_, _) => const SizedBox(),
                data: (d) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Row(
                        children: [
                          const Text('Agenda de hoje', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                          const SizedBox(width: 4),
                          if (d.todayOrders.isNotEmpty)
                            Text('· ${d.todayOrders.length}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primary)),
                          const Spacer(),
                          GestureDetector(
                            onTap: () => context.push('/provider/schedule'),
                            child: const Text('Ver semana →', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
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
                              Icon(Icons.calendar_today_outlined, color: AppColors.textTertiary, size: 20),
                              SizedBox(width: 12),
                              Text('Nenhum serviço agendado para hoje', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                            ],
                          ),
                        ),
                      )
                    else
                      ...d.todayOrders.map((o) => Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: _AgendaCard(order: o),
                      )),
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

  String _initials(String nome) {
    final parts = nome.trim().split(' ');
    if (parts.length >= 2) return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    return nome.substring(0, nome.length.clamp(0, 2)).toUpperCase();
  }

  List<RequestModel> _demoRequests() => [
    const RequestModel(id: 'd1', titulo: 'Instalação de chuveiro elétrico', descricao: '', categoriaId: '', enderecoId: '', urgencia: 'ALTA', status: 'ABERTA', clienteId: '', clienteNome: 'Ana Souza', enderecoBairro: 'Pinheiros'),
    const RequestModel(id: 'd2', titulo: 'Troca de tomadas', descricao: '', categoriaId: '', enderecoId: '', urgencia: 'MEDIA', status: 'ABERTA', clienteId: '', clienteNome: 'Pedro Alves', enderecoBairro: 'Vila Madalena'),
    const RequestModel(id: 'd3', titulo: 'Reparo em quadro elétrico', descricao: '', categoriaId: '', enderecoId: '', urgencia: 'ALTA', status: 'ABERTA', clienteId: '', clienteNome: 'Maria Lima', enderecoBairro: 'Perdizes'),
  ];
}

// ── Stat box ──────────────────────────────────────────────────────────────────
class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final String? valueSuffix;
  final String sub;
  final Color subColor;

  const _StatBox({required this.label, required this.value, this.valueSuffix, required this.sub, required this.subColor});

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
            Text(label, style: const TextStyle(fontSize: 8, color: Colors.white54, letterSpacing: 0.4, height: 1.3)),
            const SizedBox(height: 3),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(text: value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                  if (valueSuffix != null)
                    TextSpan(text: valueSuffix, style: const TextStyle(fontSize: 13, color: Colors.white70, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Text(sub, style: TextStyle(fontSize: 10, color: subColor, fontWeight: FontWeight.w600, height: 1.3), maxLines: 2),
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

  const _QuickAction({required this.icon, required this.label, this.badge, required this.onTap});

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
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(badge!, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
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

  static const _colors = [Color(0xFF4CAF50), Color(0xFF2196F3), Color(0xFFFF9800), Color(0xFF9C27B0), Color(0xFFE91E63)];

  @override
  Widget build(BuildContext context) {
    final isUrgente = request.urgencia == 'ALTA';
    final clienteName = request.clienteNome ?? 'Cliente';
    final firstName = clienteName.split(' ').first;
    final lastName = clienteName.split(' ').length > 1 ? clienteName.split(' ').last : '';
    final displayName = '$firstName${lastName.isNotEmpty ? ' ${lastName[0]}.' : ''}';
    final initials = '${firstName[0]}${lastName.isNotEmpty ? lastName[0] : ''}'.toUpperCase();
    final colorIdx = clienteName.codeUnits.first % _colors.length;
    final avatarColor = _colors[colorIdx];
    final bairro = request.enderecoBairro;
    final categoria = request.categoriaNome;

    return GestureDetector(
      onTap: () => context.push('/provider/requests/${request.id}'),
      child: Container(
        width: 220,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isUrgente ? AppColors.error.withValues(alpha: 0.35) : const Color(0xFFE8E8E6),
            width: isUrgente ? 1.5 : 1,
          ),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // URGENTE badge
            if (isUrgente) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(6)),
                child: const Text('✦ URGENTE', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 0.3)),
              ),
              const SizedBox(height: 8),
            ],
            // Avatar + name
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: avatarColor,
                  child: Text(initials, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(displayName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                if (categoria != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(color: AppColors.dark, borderRadius: BorderRadius.circular(6)),
                    child: Text(categoria, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.white), maxLines: 1),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            // Title
            Text(
              request.titulo,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, height: 1.2, color: Color(0xFF1A1A1A)),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            // Location
            if (bairro != null)
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 12, color: AppColors.textTertiary),
                  const SizedBox(width: 2),
                  Expanded(
                    child: Text(
                      bairro,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
                child: const Text('Ver detalhes', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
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

    return GestureDetector(
      onTap: () => context.push('/provider/orders/${order.id}'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8E8E6)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6, offset: const Offset(0, 1))],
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
                    order.dataAgendada != null ? AppFormatters.time(order.dataAgendada!) : '--:--',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A)),
                  ),
                  const Text('30 min', style: TextStyle(fontSize: 10, color: AppColors.textTertiary, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            // Divider
            Container(width: 1, height: 44, margin: const EdgeInsets.symmetric(horizontal: 12), color: const Color(0xFFE8E8E6)),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status pills
                  Row(
                    children: [
                      _Pill(label: isEmAndamento ? 'EM ANDAMENTO' : 'AGENDADO', color: isEmAndamento ? AppColors.primary : AppColors.info),
                      if (!isEmAndamento) ...[
                        const SizedBox(width: 6),
                        _Pill(label: 'PRÓXIMO', color: AppColors.warning),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    order.servicoTitulo ?? 'Serviço',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  ),
                  if (order.clienteNome != null)
                    Text(
                      '${order.clienteNome}${order.enderecoRua != null ? ' · ${order.enderecoRua}' : ''}',
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textTertiary, size: 20),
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
      child: Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: color, letterSpacing: 0.3)),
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
        border: Border.all(color: (isPendente ? AppColors.warning : AppColors.primary).withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: (isPendente ? AppColors.warning : AppColors.primary).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isPendente ? Icons.hourglass_top_rounded : Icons.verified_user_outlined,
              color: isPendente ? AppColors.warning : AppColors.primary,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isPendente ? 'Verificação em análise' : 'Complete sua verificação',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                Text(isPendente ? 'Aprovação em até 2 dias úteis' : 'Envie documentos para receber pagamentos',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
          if (!isPendente)
            GestureDetector(
              onTap: () => context.push('/onboarding/kyc'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
                child: const Text('Verificar', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ),
        ],
      ),
    );
  }
}
