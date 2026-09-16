import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/kyc_status_provider.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../auth/models/user_model.dart';
import '../../auth/providers/auth_provider.dart';

import '../../providers/providers/provider_profile_provider.dart';
import '../../requests/models/request_model.dart';
import '../../requests/screens/requests_list_screen.dart';
import 'addresses_screen.dart';

class _RequestsSummary {
  final int active;
  final int historical;

  const _RequestsSummary({required this.active, required this.historical});

  factory _RequestsSummary.fromRequests(List<RequestModel> requests) {
    var active = 0;
    var historical = 0;
    for (final request in requests) {
      final status = request.normalizedStatus;
      if (status == 'FECHADA' || status == 'CANCELADA') {
        historical++;
      } else {
        active++;
      }
    }
    return _RequestsSummary(active: active, historical: historical);
  }

  String get label =>
      '$active ativa${active == 1 ? '' : 's'} · $historical historica${historical == 1 ? '' : 's'}';
}

class ProfileScreen extends ConsumerStatefulWidget {
  final bool isProvider;
  const ProfileScreen({super.key, this.isProvider = false});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _notifEnabled = true;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final kycStatus = ref.watch(kycStatusProvider).valueOrNull;
    final addressesCount = ref
        .watch(addressesProvider)
        .maybeWhen(data: (addresses) => addresses.length, orElse: () => null);
    final requestsSummary = ref
        .watch(clientRequestsProvider)
        .maybeWhen(data: _RequestsSummary.fromRequests, orElse: () => null);
    String? providerId;
    if (widget.isProvider) {
      final providerProfile = ref.watch(providerProfileProvider).valueOrNull;
      providerId = providerProfile == null
          ? null
          : providerProfile['id']?.toString();
    }
    final topPad = MediaQuery.of(context).padding.top;

    if (user == null) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(authProvider);
          ref.invalidate(addressesProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(bottom: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: topPad),

              // ── Top title row ─────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 16),
                child: Row(
                  children: [
                    const Text(
                      'Minha conta',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => context.push('/notifications'),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.notifications_outlined,
                          size: 20,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── User card (dark gradient) ─────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _UserCard(
                  user: user,
                  isProvider: widget.isProvider,
                  addressesCount: addressesCount,
                ),
              ),

              const SizedBox(height: 24),

              // ── Conta ────────────────────────────────────────────────
              _Section(
                title: 'Conta',
                items: [
                  _Item(
                    icon: Icons.person_outline_rounded,
                    title: 'Dados pessoais',
                    subtitle: 'Nome, telefone, foto',
                    onTap: () => context.push('/profile/edit'),
                  ),
                  _Item(
                    icon: Icons.location_on_outlined,
                    title: 'Meus endereços',
                    subtitle: addressesCount == null
                        ? 'Carregando...'
                        : '$addressesCount cadastrado${addressesCount == 1 ? '' : 's'}',
                    onTap: () => context.push('/profile/addresses'),
                  ),
                  _Item(
                    icon: Icons.lock_outline_rounded,
                    title: 'Segurança & senha',
                    subtitle: user.senhaAlteradaEm != null
                        ? 'Última alteração ${AppFormatters.relativeLong(user.senhaAlteradaEm!)}'
                        : 'Senha nunca foi alterada',
                    onTap: () => context.push('/profile/security'),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // ── Role-specific sections ─────────────────────────────────
              if (widget.isProvider) ...[
                _Section(
                  title: 'Atuação profissional',
                  trailing: GestureDetector(
                    onTap: providerId == null || providerId.isEmpty
                        ? null
                        : () => _openPublicProfile(providerId!),
                    child: const Text(
                      'Ver perfil público',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  items: [
                    _Item(
                      icon: Icons.work_outline_rounded,
                      title: 'Perfil profissional',
                      subtitle: 'Bio, especialidades, área',
                      onTap: () =>
                          context.push('/provider/professional-profile'),
                    ),
                    _Item(
                      icon: Icons.verified_user_outlined,
                      title: 'Verificação KYC',
                      subtitle: 'Identidade e documentos',
                      badge: _KycBadge(status: kycStatus),
                      onTap: () => context.push('/onboarding/kyc'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _Section(
                  title: 'Financeiro',
                  items: [
                    _Item(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Carteira',
                      subtitle: 'Saldo, saques e extrato',
                      onTap: () => context.push('/wallet'),
                    ),
                  ],
                ),
              ] else ...[
                _Section(
                  title: 'Minhas contratações',
                  items: [
                    _Item(
                      icon: Icons.receipt_long_outlined,
                      title: 'Minhas solicitações',
                      subtitle: requestsSummary?.label ?? 'Carregando...',
                      onTap: () => context.push('/client/requests'),
                    ),
                    _Item(
                      icon: Icons.verified_user_outlined,
                      title: 'Verificação KYC',
                      subtitle: 'Identidade e documentos',
                      badge: _KycBadge(status: kycStatus),
                      onTap: () => context.push('/onboarding/kyc'),
                    ),
                    _Item(
                      icon: Icons.calendar_today_outlined,
                      title: 'Agenda',
                      subtitle: 'Marque e acompanhe serviços agendados',
                      onTap: () => context.push('/client/schedule'),
                    ),
                    _Item(
                      icon: Icons.star_outline_rounded,
                      title: 'Avaliações que enviei',
                      subtitle: '11 prestadores avaliados',
                      onTap: () => context.push('/profile/reviews'),
                    ),
                    _Item(
                      icon: Icons.payments_outlined,
                      title: 'Pagamentos',
                      subtitle: 'Pague OS e acompanhe cobrancas',
                      onTap: () => context.push('/client/payments'),
                    ),
                    _Item(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Meus cartoes',
                      subtitle: 'Cartoes cadastrados para pagamentos',
                      onTap: () => context.push('/client/cards'),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 20),

              // ── Preferências ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Preferências',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFEEEEEE)),
                      ),
                      child: Column(
                        children: [
                          _ToggleItem(
                            icon: Icons.notifications_outlined,
                            title: 'Notificações',
                            subtitle: 'Avisos de OS, mensagens e promoções',
                            value: _notifEnabled,
                            onChanged: (v) => setState(() => _notifEnabled = v),
                          ),
                          const Divider(height: 1, indent: 56),
                          _NavItem(
                            icon: Icons.tune_rounded,
                            title: 'Configuracao plataforma',
                            onTap: () =>
                                context.push('/profile/platform-settings'),
                          ),
                          const Divider(height: 1, indent: 56),
                          _NavItem(
                            icon: Icons.help_outline_rounded,
                            title: 'Central de ajuda',
                            onTap: () => _showComingSoon('Central de ajuda'),
                          ),
                          const Divider(height: 1, indent: 56),
                          _NavItem(
                            icon: Icons.info_outline_rounded,
                            title: 'Sobre o Workin',
                            trailing: const Text(
                              'v1.0.0',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textTertiary,
                              ),
                            ),
                            onTap: () => _showComingSoon('Sobre o Workin'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── Logout ─────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _LogoutButton(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature em breve.'),
        backgroundColor: AppColors.textPrimary,
      ),
    );
  }

  void _openPublicProfile(String providerId) {
    final target = '/providers/${Uri.encodeComponent(providerId)}';
    if (GoRouterState.of(context).uri.toString() == target) return;
    context.push(target);
  }
}

// ── User card ─────────────────────────────────────────────────────────────────
class _UserCard extends StatelessWidget {
  final UserModel user;
  final bool isProvider;
  final int? addressesCount;

  const _UserCard({
    required this.user,
    required this.isProvider,
    required this.addressesCount,
  });

  int get _completion {
    var score = 0;
    if (user.nome.trim().isNotEmpty) score += 20;
    if (user.email.trim().isNotEmpty) score += 20;
    if ((user.telefone ?? '').trim().isNotEmpty) score += 20;
    if ((user.fotoPerfil ?? '').trim().isNotEmpty) score += 20;

    if (isProvider) {
      if (user.isVerificado) score += 20;
    } else {
      if ((addressesCount ?? 0) > 0) score += 20;
    }

    return score.clamp(0, 100);
  }

  String get _nextRoute {
    if ((user.telefone ?? '').trim().isEmpty ||
        (user.fotoPerfil ?? '').trim().isEmpty) {
      return '/profile/edit';
    }
    if (!isProvider && (addressesCount ?? 0) == 0) {
      return '/profile/addresses';
    }
    if (isProvider && !user.isVerificado) {
      return '/onboarding/kyc';
    }
    return '/profile/edit';
  }

  @override
  Widget build(BuildContext context) {
    final completion = _completion;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1C0B2E), Color(0xFF2D0A4E)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar + info row
          Row(
            children: [
              // Avatar with + button
              Stack(
                children: [
                  AppAvatar(
                    name: user.nome,
                    imageUrl: user.fotoPerfil,
                    radius: 30,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: GestureDetector(
                      onTap: () => context.push('/profile/edit'),
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFF1C0B2E),
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          size: 13,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),

              // Name + email + badge
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.nome,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.65),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    // Role badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isProvider ? 'PRESTADOR' : 'CLIENTE',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Progress bar row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PERFIL · $completion% COMPLETO',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.65),
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: completion / 100,
                        minHeight: 5,
                        backgroundColor: Colors.white.withValues(alpha: 0.15),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              GestureDetector(
                onTap: () => context.push(_nextRoute),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Completar',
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
        ],
      ),
    );
  }
}

// ── Section ───────────────────────────────────────────────────────────────────
class _Section extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final List<_Item> items;
  const _Section({required this.title, this.trailing, required this.items});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (trailing != null) ...[const Spacer(), trailing!],
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFEEEEEE)),
            ),
            child: Column(
              children: List.generate(items.length * 2 - 1, (i) {
                if (i.isOdd) return const Divider(height: 1, indent: 56);
                final item = items[i ~/ 2];
                final isFirst = i == 0;
                final isLast = i == items.length * 2 - 2;
                return _MenuRow(
                  icon: item.icon,
                  title: item.title,
                  subtitle: item.subtitle,
                  badge: item.badge,
                  onTap: item.onTap,
                  isFirst: isFirst,
                  isLast: isLast,
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _Item {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? badge;
  final VoidCallback onTap;
  const _Item({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badge,
    required this.onTap,
  });
}

// ── Menu row ──────────────────────────────────────────────────────────────────
class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? badge;
  final VoidCallback onTap;
  final bool isFirst;
  final bool isLast;

  const _MenuRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badge,
    required this.onTap,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(isFirst ? 16 : 0),
        topRight: Radius.circular(isFirst ? 16 : 0),
        bottomLeft: Radius.circular(isLast ? 16 : 0),
        bottomRight: Radius.circular(isLast ? 16 : 0),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: AppColors.textSecondary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (badge != null)
              badge!
            else
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.textTertiary,
              ),
          ],
        ),
      ),
    );
  }
}

// ── Toggle item ───────────────────────────────────────────────────────────────
class _ToggleItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.textSecondary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppColors.primary,
            activeThumbColor: Colors.white,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: const Color(0xFFDDDDDD),
            trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
          ),
        ],
      ),
    );
  }
}

// ── Nav item (no toggle) ──────────────────────────────────────────────────────
class _NavItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.title,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: AppColors.textSecondary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            trailing ??
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.textTertiary,
                ),
          ],
        ),
      ),
    );
  }
}

// ── KYC badge ─────────────────────────────────────────────────────────────────
class _KycBadge extends StatelessWidget {
  final KycStatus? status;
  const _KycBadge({required this.status});

  Color get _cor => switch (status) {
    KycStatus.aprovado => AppColors.success,
    KycStatus.recusado => AppColors.error,
    _ => AppColors.warning,
  };

  IconData get _icone => switch (status) {
    KycStatus.aprovado => Icons.check_circle_rounded,
    KycStatus.recusado => Icons.gpp_bad_rounded,
    _ => Icons.hourglass_empty_rounded,
  };

  String get _rotulo => switch (status) {
    KycStatus.aprovado => 'APROVADO',
    KycStatus.recusado => 'RECUSADO',
    KycStatus.pendente => 'PENDENTE',
    _ => 'NÃO ENVIADO',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _cor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icone, size: 11, color: _cor),
          const SizedBox(width: 3),
          Text(
            _rotulo,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: _cor,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Logout ────────────────────────────────────────────────────────────────────
class _LogoutButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () async {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              'Sair da conta',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Tem certeza que deseja sair?'),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => ctx.pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Sair'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => ctx.pop(false),
                    child: const Text('Cancelar'),
                  ),
                ),
              ],
            ),
          ),
        );
        if (ok == true) {
          await ref.read(authProvider.notifier).logout();
          if (context.mounted) context.go('/login');
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFDEDEC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.logout_rounded, size: 18, color: AppColors.error),
            const SizedBox(width: 8),
            Text(
              'Sair da conta',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.error,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
