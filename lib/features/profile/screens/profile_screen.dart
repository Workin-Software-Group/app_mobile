import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_links.dart';
import '../../../core/providers/kyc_status_provider.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/confirmacao_sheet.dart';
import '../../../core/widgets/workin_icon.dart';
import '../../auth/providers/auth_provider.dart';
import '../../notifications/providers/notificacao_prefs_provider.dart';
import '../../notifications/services/agenda_reminder_scheduler.dart';
import '../../notifications/widgets/notification_bell_icon.dart';

import '../../providers/providers/provider_profile_provider.dart';
import '../../requests/models/request_model.dart';
import '../../requests/screens/requests_list_screen.dart';
import '../../reviews/screens/sent_reviews_screen.dart';
import '../widgets/perfil_widgets.dart';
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

  @override
  bool operator ==(Object other) =>
      other is _RequestsSummary &&
      other.active == active &&
      other.historical == historical;

  @override
  int get hashCode => Object.hash(active, historical);
}

class ProfileScreen extends ConsumerStatefulWidget {
  final bool isProvider;
  const ProfileScreen({super.key, this.isProvider = false});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  static const _trilhoSemBorda = WidgetStatePropertyAll<Color>(
    Colors.transparent,
  );

  Future<void> _alternarNotificacoes(bool habilitadas) async {
    if (habilitadas) {
      final ok = await AgendaReminderScheduler.instance.pedirPermissao();
      if (!ok) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Permita notificações para receber lembretes.'),
          ),
        );
        return;
      }
    }
    await ref
        .read(notificacaoPrefsProvider.notifier)
        .setHabilitadas(habilitadas);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final kycStatus = ref.watch(kycStatusProvider).valueOrNull;
    final addressesCount = ref.watch(
      addressesProvider.select(
        (enderecos) => enderecos.maybeWhen(
          data: (lista) => lista.length,
          orElse: () => null,
        ),
      ),
    );
    final sentReviewsCount = widget.isProvider
        ? null
        : ref.watch(
            // -1: falhou ao carregar; null: carregando.
            sentReviewsProvider.select(
              (r) => r.hasError ? -1 : r.valueOrNull?.length,
            ),
          );
    final requestsSummary = widget.isProvider
        ? null
        : ref.watch(
            clientRequestsProvider.select(
              (solicitacoes) => solicitacoes.maybeWhen(
                data: _RequestsSummary.fromRequests,
                orElse: () => null,
              ),
            ),
          );
    String? providerId;
    if (widget.isProvider) {
      final providerProfile = ref.watch(providerProfileProvider).valueOrNull;
      providerId = providerProfile == null
          ? null
          : providerProfile['id']?.toString();
    }
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom + 32;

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
          await ref.read(authProvider.notifier).init();
          ref.invalidate(addressesProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(bottom: bottomPad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: topPad),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Perfil',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Notificações',
                      onPressed: () => context.push('/notifications'),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surfaceVariant,
                        fixedSize: const Size(44, 44),
                        overlayColor: AppColors.dark,
                      ),
                      icon: const NotificationBellIcon(
                        color: AppColors.dark,
                      ),
                    ),
                  ],
                ),
              ),
              CabecalhoPerfil(
                nome: user.nome,
                tipoConta: widget.isProvider ? 'Prestador' : 'Cliente',
                fotoUrl: user.fotoPerfil,
                verificado: user.isVerificado,
                premium: user.isPremium,
                onTap: () => context.push('/profile/edit'),
              ),

              const RotuloSecao('Conta'),
              LinhaPerfil(
                icone: WorkinIcons.usuario,
                titulo: 'Dados pessoais',
                subtitulo: 'Nome, telefone, foto',
                onTap: () => context.push('/profile/edit'),
              ),
              LinhaPerfil(
                icone: WorkinIcons.localizacao,
                titulo: 'Meus endereços',
                subtitulo: addressesCount == null
                    ? 'Carregando...'
                    : '$addressesCount cadastrado${addressesCount == 1 ? '' : 's'}',
                onTap: () => context.push('/profile/addresses'),
              ),
              LinhaPerfil(
                icone: WorkinIcons.cadeado,
                titulo: 'Segurança & senha',
                subtitulo: user.senhaAlteradaEm != null
                    ? 'Última alteração ${AppFormatters.relativeLong(user.senhaAlteradaEm!)}'
                    : 'Senha nunca foi alterada',
                onTap: () => context.push('/profile/security'),
              ),

              if (widget.isProvider) ...[
                const RotuloSecao('Atuação profissional'),
                LinhaPerfil(
                  icone: WorkinIcons.reparos,
                  titulo: 'Perfil profissional',
                  subtitulo: 'Bio, especialidades, área',
                  onTap: () => context.push('/provider/professional-profile'),
                ),
                if (providerId != null && providerId.isNotEmpty)
                  LinhaPerfil(
                    icone: WorkinIcons.mostrar,
                    titulo: 'Ver perfil público',
                    subtitulo: 'Como os clientes veem você',
                    onTap: () => _openPublicProfile(providerId!),
                  ),
                LinhaPerfil(
                  icone: WorkinIcons.documentoVerificado,
                  titulo: 'Verificação KYC',
                  subtitulo: 'Identidade e documentos',
                  selo: _seloKyc(kycStatus),
                  onTap: () => context.push('/onboarding/kyc'),
                ),
              ] else ...[
                const RotuloSecao('Minhas contratações'),
                LinhaPerfil(
                  icone: WorkinIcons.prancheta,
                  titulo: 'Minhas solicitações',
                  subtitulo: requestsSummary?.label ?? 'Carregando...',
                  onTap: () => context.push('/client/requests'),
                ),
                LinhaPerfil(
                  icone: WorkinIcons.documentoVerificado,
                  titulo: 'Verificação KYC',
                  subtitulo: 'Identidade e documentos',
                  selo: _seloKyc(kycStatus),
                  onTap: () => context.push('/onboarding/kyc'),
                ),
                LinhaPerfil(
                  icone: WorkinIcons.agenda,
                  titulo: 'Agenda',
                  subtitulo: 'Marque e acompanhe serviços agendados',
                  onTap: () => context.push('/client/schedule'),
                ),
                LinhaPerfil(
                  icone: WorkinIcons.estrela,
                  titulo: 'Avaliações que enviei',
                  subtitulo: switch (sentReviewsCount) {
                    null => 'Carregando...',
                    -1 => 'Veja os prestadores que você avaliou',
                    0 => 'Nenhuma avaliação enviada',
                    1 => '1 prestador avaliado',
                    final n => '$n prestadores avaliados',
                  },
                  onTap: () => context.push('/profile/reviews'),
                ),
              ],

              const RotuloSecao('Preferências'),
              Consumer(
                builder: (context, ref, _) {
                  final prefs = ref.watch(notificacaoPrefsProvider);
                  return LinhaPerfil(
                    icone: WorkinIcons.sino,
                    titulo: 'Notificações',
                    subtitulo: 'Avisos de OS, mensagens e lembretes da agenda',
                    mostrarSeta: false,
                    trailing: Switch(
                      value: prefs.habilitadas,
                      onChanged: (v) => _alternarNotificacoes(v),
                      activeTrackColor: AppColors.dark,
                      activeThumbColor: Colors.white,
                      inactiveThumbColor: Colors.white,
                      inactiveTrackColor: const Color(0xFFDDDDDD),
                      trackOutlineColor: _trilhoSemBorda,
                    ),
                  );
                },
              ),
              LinhaPerfil(
                icone: WorkinIcons.filtros,
                titulo: 'Configurações da plataforma',
                onTap: () => context.push('/profile/platform-settings'),
              ),
              LinhaPerfil(
                icone: WorkinIcons.info,
                titulo: 'Central de ajuda',
                onTap: () => context.push('/profile/help'),
              ),
              LinhaPerfil(
                icone: WorkinIcons.documento,
                titulo: 'Termos de uso',
                onTap: () => _abrirLink(urlTermosDeUso),
              ),
              LinhaPerfil(
                icone: WorkinIcons.escudo,
                titulo: 'Política de privacidade',
                onTap: () => _abrirLink(urlPoliticaDePrivacidade),
              ),
              LinhaPerfil(
                icone: WorkinIcons.sair,
                titulo: 'Sair',
                mostrarSeta: false,
                onTap: _sair,
              ),
              const _Versao(),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _abrirLink(String url) async {
    final aberto = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!aberto && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o link')),
      );
    }
  }

  void _openPublicProfile(String providerId) {
    final target = '/providers/${Uri.encodeComponent(providerId)}';
    if (GoRouterState.of(context).uri.toString() == target) return;
    context.push(target);
  }

  Future<void> _sair() async {
    final confirmou = await mostrarConfirmacao(
      context,
      titulo: 'Tem certeza que deseja sair?',
      mensagem: 'Você vai precisar entrar com seu e-mail e senha novamente.',
    );
    if (!confirmou) return;
    await ref.read(authProvider.notifier).logout();
    if (mounted) context.go('/login');
  }

  Widget? _seloKyc(KycStatus? status) => switch (status) {
    KycStatus.aprovado => const SeloPerfil(
      texto: 'Verificado',
      cor: AppColors.success,
    ),
    KycStatus.pendente => const SeloPerfil(
      texto: 'Pendente',
      cor: AppColors.warning,
    ),
    KycStatus.recusado => const SeloPerfil(
      texto: 'Recusado',
      cor: AppColors.error,
    ),
    KycStatus.naoEnviado => const SeloPerfil(
      texto: 'Não enviado',
      cor: AppColors.textSecondary,
    ),
    null => null,
  };
}

class _Versao extends StatelessWidget {
  const _Versao();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snap) {
        final info = snap.data;
        if (info == null) return const SizedBox(height: 24);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Text(
            'Versão ${info.version} (${info.buildNumber})',
            style: const TextStyle(fontSize: 13, color: AppColors.textTertiary),
          ),
        );
      },
    );
  }
}
