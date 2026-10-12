import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/home_notice.dart';
import '../../../core/utils/formatters.dart';
import '../../auth/providers/auth_provider.dart';
import '../../notifications/widgets/notification_bell_icon.dart';
import '../../requests/models/request_model.dart';
import '../../schedule/providers/schedule_provider.dart';
import '../../schedule/widgets/agenda_home_card.dart';
import '../providers/home_provider.dart';
import '../widgets/inicio_widgets.dart';
import '../../../core/utils/categoria_icone.dart';
import '../../requests/widgets/solicitacoes_widgets.dart';
import '../../../core/widgets/workin_icon.dart';

class ProviderHomeScreen extends ConsumerStatefulWidget {
  const ProviderHomeScreen({super.key});

  @override
  ConsumerState<ProviderHomeScreen> createState() => _ProviderHomeScreenState();
}

class _ProviderHomeScreenState extends ConsumerState<ProviderHomeScreen> {
  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final nome = (user?.nome ?? '').trim();
    final homeAsync = ref.watch(providerHomeProvider);
    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: RefreshIndicator(
        color: AppColors.primary,
        displacement: 120,
        onRefresh: () async {
          invalidateSchedule(ref);
          ref.invalidate(providerHomeProvider);
          await ref.read(providerHomeProvider.future);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, topPad + 16, 12, 0),
                child: TopoInicio(
                  nome: nome,
                  fotoUrl: user?.fotoPerfil,
                  linha1: saudacaoDoHorario(DateTime.now()),
                  linha2: nome.isEmpty
                      ? 'Olá!'
                      : 'Olá, ${nome.split(' ').first}',
                  onPerfil: () => context.push('/profile'),
                  onNotificacoes: () => context.push('/notifications'),
                  sino: const NotificationBellIcon(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const TituloSecao('Seu desempenho'),
                    const SizedBox(height: 10),
                    homeAsync.when(
                      loading: () => const SizedBox(height: 110),
                      error: (_, _) => const SizedBox.shrink(),
                      data: (d) => IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: CardIndicador(
                                icone: WorkinIcons.reparos,
                                rotulo: 'Serviços',
                                valor: '${d.totalServicos}',
                                complemento: d.totalAvaliacoes > 0
                                    ? '${d.totalAvaliacoes} avaliações'
                                    : 'sem avaliações',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: CardIndicador(
                                icone: WorkinIcons.estrela,
                                rotulo: 'Nota',
                                valor: d.avaliacao > 0
                                    ? d.avaliacao.toStringAsFixed(1)
                                    : '–',
                                complemento: d.totalAvaliacoes > 0
                                    ? '${d.totalAvaliacoes} reviews'
                                    : 'sem reviews',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: CardIndicador(
                                icone: WorkinIcons.check,
                                rotulo: 'Aceite',
                                valor:
                                    '${(100 - d.taxaCancelamento).clamp(0, 100).toInt()}%',
                                complemento: d.tempoRespostaMinutos > 0
                                    ? 'resposta em ${d.tempoRespostaMinutos} min'
                                    : 'resposta –',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (homeAsync.hasError)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _HomeErrorBanner(
                          onRetry: () => ref.invalidate(providerHomeProvider),
                        ),
                      ),
                    const SizedBox(height: 4),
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
                        child: HomeNotice(
                          icon: WorkinIcons.atualizar,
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
                            TituloSecao(
                              reqs.isEmpty
                                  ? 'Solicitações em aberto'
                                  : 'Solicitações em aberto (${reqs.length})',
                              acao: 'Ver todas',
                              onAcao: () => context.go('/provider/requests'),
                            ),
                            const SizedBox(height: 4),
                            if (reqs.isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 20),
                                child: HomeNotice(
                                  icon: WorkinIcons.propostas,
                                  label:
                                      'Nenhuma solicitação em aberto no momento',
                                  onTap: () => context.go('/provider/requests'),
                                ),
                              )
                            else
                              for (final request in reqs.take(3))
                                Padding(
                                  key: ValueKey(request.id),
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _cardSolicitacaoAberta(
                                    context,
                                    request,
                                  ),
                                ),
                            const SizedBox(height: 20),
                          ],
                        );
                      },
                    ),
                    const AgendaHomeCard(),
                    const SizedBox(height: 16),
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
          ],
        ),
      ),
    );
  }
}

// ── Indicadores ───────────────────────────────────────────────────────────
/// Card de solicitação em aberto (mesmo card da tela de Solicitações), com a
/// foto do cliente no lugar do ícone da categoria.
Widget _cardSolicitacaoAberta(BuildContext context, RequestModel request) {
  void abrir() =>
      context.push('/provider/requests/${Uri.encodeComponent(request.id)}');
  final cliente = request.clienteNome ?? 'Cliente';
  final categoria = request.categoriaNome?.trim();
  // A foto do cliente ocupa o lugar do ícone; a categoria vai no texto.
  final quem = categoria == null || categoria.isEmpty
      ? cliente
      : '$categoria · $cliente';
  final local = [
    request.enderecoBairro,
    request.enderecoCidade,
  ].whereType<String>().where((t) => t.trim().isNotEmpty).join(' · ');
  return CardSolicitacao(
    icone: iconeDaCategoria(request.categoriaNome ?? ''),
    avatar: AppAvatar(name: cliente, imageUrl: request.clienteFoto, radius: 22),
    titulo: request.titulo.trim().isEmpty
        ? 'Solicitação sem título'
        : request.titulo,
    status: StatusVisual(
      request.criadoEm == null
          ? quem
          : '$quem · ${AppFormatters.timeAgo(request.criadoEm!)}',
      AppColors.textSecondary,
      WorkinIcons.usuario,
    ),
    descricao: request.descricao.isEmpty ? null : request.descricao,
    local: local.isEmpty ? null : local,
    urgencia: request.urgencia,
    onTap: abrir,
    acoes: [
      AcaoCard('Ver detalhes', abrir),
      AcaoCard('Enviar proposta', abrir),
    ],
  );
}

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
            child: const WorkinIcon(
              WorkinIcons.semConexao,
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
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: WorkinIcon(
                isPendente
                    ? WorkinIcons.ampulheta
                    : WorkinIcons.documentoVerificado,
                color: AppColors.primary,
                maskColor: AppColors.primaryLight,
                size: 30,
              ),
            ),
          ),
          const SizedBox(width: 14),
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
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isPendente
                      ? 'Aprovação em até 2 dias úteis'
                      : 'Envie documentos para receber pagamentos',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (!isPendente)
            TextButton(
              onPressed: () => context.push('/onboarding/kyc'),
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Verificar',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  WorkinIcon(
                    WorkinIcons.chevronDireita,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
