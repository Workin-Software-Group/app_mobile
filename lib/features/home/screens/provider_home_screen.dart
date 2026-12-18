import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/categoria_icone.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/solicitante_info.dart';
import '../../../core/widgets/home_notice.dart';
import '../../../core/widgets/kyc_banner.dart';
import '../../../core/widgets/workin_icon.dart';
import '../../auth/providers/auth_provider.dart';
import '../../notifications/widgets/notification_bell_icon.dart';
import '../../requests/models/request_model.dart';
import '../../requests/widgets/data_atendimento_badge.dart';
import '../../schedule/providers/schedule_provider.dart';
import '../../schedule/widgets/agenda_home_card.dart';
import '../../wallet/wallet_providers.dart';
import '../providers/home_provider.dart';
import '../widgets/inicio_prestador_widgets.dart';
import '../widgets/inicio_widgets.dart';

class ProviderHomeScreen extends ConsumerStatefulWidget {
  const ProviderHomeScreen({super.key});

  @override
  ConsumerState<ProviderHomeScreen> createState() => _ProviderHomeScreenState();
}

class _ProviderHomeScreenState extends ConsumerState<ProviderHomeScreen> {
  /// Botão de olho: esconde o saldo e os números do desempenho.
  bool _ocultarValores = false;

  static const _oculto = '•••';
  static final _nota = NumberFormat.decimalPatternDigits(
    locale: 'pt_BR',
    decimalDigits: 1,
  );
  static final _percentual = NumberFormat.percentPattern('pt_BR')
    ..maximumFractionDigits = 1;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final nome = (user?.nome ?? '').trim();
    final homeAsync = ref.watch(providerHomeProvider);
    final saldo = ref.watch(walletProvider).valueOrNull?.saldo;
    final topPad = MediaQuery.of(context).padding.top;

    String valor(String texto) => _ocultarValores ? _oculto : texto;
    // Os complementos também têm números; somem junto com os valores.
    String? complemento(String texto) => _ocultarValores ? null : texto;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: RefreshIndicator(
        color: AppColors.primary,
        displacement: 120,
        onRefresh: () async {
          invalidateSchedule(ref);
          ref.invalidate(walletProvider);
          ref.invalidate(providerHomeProvider);
          await ref.read(providerHomeProvider.future);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, topPad + 12, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── Topo: foto, saldo, olho e sino ──────────────────
                    Row(
                      children: [
                        AvatarPerfil(
                          nome: nome,
                          fotoUrl: user?.fotoPerfil,
                          // '/profile' é o perfil do shell de cliente.
                          onTap: () => context.go('/provider/profile'),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: PilulaSaldo(
                              texto: saldo == null
                                  ? 'Carteira'
                                  : _ocultarValores
                                  ? 'R\$ ••••'
                                  : AppFormatters.currency(saldo),
                              onTap: () => context.push('/wallet'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: _ocultarValores
                              ? 'Mostrar valores'
                              : 'Ocultar valores',
                          onPressed: () => setState(
                            () => _ocultarValores = !_ocultarValores,
                          ),
                          style: _estiloRedondo,
                          icon: WorkinIcon(
                            _ocultarValores
                                ? WorkinIcons.ocultar
                                : WorkinIcons.mostrar,
                            size: 20,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Notificações',
                          onPressed: () => context.push('/notifications'),
                          style: _estiloRedondo,
                          icon: const NotificationBellIcon(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      saudacaoDoHorario(DateTime.now()),
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      nome.isEmpty ? 'Olá!' : 'Olá, ${nome.split(' ').first}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Desempenho ──────────────────────────────────────
                    const TituloSecao('Seu desempenho'),
                    const SizedBox(height: 14),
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
                                valor: valor(
                                  d.servicosConcluidos?.toString() ?? '–',
                                ),
                                complemento: complemento(
                                  d.servicosConcluidos == null
                                      ? 'indisponível'
                                      : 'concluídos',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: CardIndicador(
                                icone: WorkinIcons.estrela,
                                rotulo: 'Nota',
                                valor: valor(
                                  d.avaliacao > 0
                                      ? _nota.format(d.avaliacao)
                                      : '–',
                                ),
                                complemento: complemento(
                                  d.totalAvaliacoes > 0
                                      ? '${d.totalAvaliacoes} avaliações'
                                      : 'sem avaliações',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: CardIndicador(
                                icone: WorkinIcons.check,
                                rotulo: 'Aceite',
                                valor: valor(switch (d.taxaAceite) {
                                  null => '–',
                                  final taxa => _percentual.format(taxa / 100),
                                }),
                                complemento: complemento(switch ((
                                  d.servicosConcluidos,
                                  d.taxaAceite,
                                )) {
                                  (null, _) => 'indisponível',
                                  (_, null) => 'sem decisões',
                                  _ => 'das propostas decididas',
                                }),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ── Atalhos ─────────────────────────────────────────
                    const TituloSecao('Atalhos'),
                    const SizedBox(height: 10),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 352),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: AtalhoBloco(
                                icone: WorkinIcons.prancheta,
                                rotulo: 'Solicitações',
                                onTap: () => context.go('/provider/requests'),
                              ),
                            ),
                            Expanded(
                              child: AtalhoBloco(
                                icone: WorkinIcons.agenda,
                                rotulo: 'Agenda',
                                onTap: () => context.push('/provider/schedule'),
                              ),
                            ),
                            Expanded(
                              child: AtalhoBloco(
                                icone: WorkinIcons.seloVerificado,
                                rotulo: 'Perfil profissional',
                                onTap: () => context.push(
                                  '/provider/professional-profile',
                                ),
                              ),
                            ),
                            Expanded(
                              child: AtalhoBloco(
                                icone: WorkinIcons.estrelaVazia,
                                rotulo: 'Avaliações',
                                onTap: () => context.push(
                                  '/provider/professional-profile/reviews',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    if (homeAsync.hasError)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _HomeErrorBanner(
                          onRetry: () => ref.invalidate(providerHomeProvider),
                        ),
                      ),

                    // ── Verificação (KYC) ───────────────────────────────
                    const KycBanner(
                      textoAprovacao:
                          'Sem ela você não envia propostas nem recebe pagamentos.',
                    ),

                    // ── Solicitações em aberto ──────────────────────────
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
                        padding: const EdgeInsets.only(bottom: 20),
                        child: HomeNotice(
                          icon: WorkinIcons.atualizar,
                          label:
                              'Não foi possível carregar as solicitações. Tentar novamente',
                          onTap: () => ref.invalidate(providerHomeProvider),
                        ),
                      ),
                      data: (d) => _SolicitacoesEmAberto(
                        d.openRequests,
                        semEndereco: d.semEndereco,
                      ),
                    ),
                    const AgendaHomeCard(),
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

final _estiloRedondo = IconButton.styleFrom(
  backgroundColor: AppColors.surfaceVariant,
  fixedSize: const Size(44, 44),
);

/// Carrossel "Explore mais" com as solicitações abertas perto do prestador.
class _SolicitacoesEmAberto extends StatelessWidget {
  const _SolicitacoesEmAberto(this.reqs, {this.semEndereco = false});

  final List<RequestModel> reqs;
  final bool semEndereco;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TituloSecao(
          reqs.isEmpty
              ? 'Solicitações em aberto'
              : 'Solicitações em aberto (${reqs.length})',
          acao: 'Ver todas',
          onAcao: () => context.go('/provider/requests'),
        ),
        const Text(
          'Pedidos perto de você esperando proposta',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        if (semEndereco)
          HomeNotice(
            icon: WorkinIcons.localizacao,
            label: 'Cadastre seu endereço para ver solicitações do seu estado',
            onTap: () => context.push('/profile/addresses'),
          )
        else if (reqs.isEmpty)
          HomeNotice(
            icon: WorkinIcons.propostas,
            label: 'Nenhuma solicitação em aberto no momento',
            onTap: () => context.go('/provider/requests'),
          )
        else
          SingleChildScrollView(
            key: const Key('carrossel-solicitacoes'),
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, request) in reqs.indexed) ...[
                  if (i > 0) const SizedBox(width: 12),
                  SizedBox(
                    key: ValueKey(request.id),
                    width: 232,
                    child: _cardSolicitacao(context, request),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 24),
      ],
    );
  }
}

Widget _cardSolicitacao(BuildContext context, RequestModel request) {
  void abrir() =>
      context.push('/provider/requests/${Uri.encodeComponent(request.id)}');
  final cliente = request.clienteNome ?? 'Cliente';
  final categoria = request.categoriaNome?.trim();
  String juntar(List<String?> partes) =>
      partes.whereType<String>().where((t) => t.trim().isNotEmpty).join(' · ');
  return CardExplorar(
    icone: iconeDaCategoria(categoria ?? ''),
    etiqueta: juntar([
      categoria == null || categoria.isEmpty ? 'Serviço' : categoria,
      if (request.criadoEm != null) AppFormatters.timeAgo(request.criadoEm!),
    ]),
    titulo: request.titulo.trim().isEmpty
        ? 'Solicitação sem título'
        : request.titulo,
    avatar: SolicitanteAvatar(
      name: cliente,
      photoUrl: request.clienteFoto,
      radius: SolicitanteAvatarSize.md,
    ),
    subtitulo: juntar([
      cliente,
      request.enderecoBairro,
      request.enderecoCidade,
    ]),
    urgente: request.urgencia == 'ALTA',
    destaque: switch (request.dataAtendimento) {
      final data? => DataAtendimentoBadge(
        data: data,
        hora: request.horaAtendimento,
        compacto: true,
      ),
      null => null,
    },
    acao: 'Enviar proposta',
    onAcao: abrir,
    onTap: abrir,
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
