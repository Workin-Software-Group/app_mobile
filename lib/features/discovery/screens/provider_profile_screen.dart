import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/star_rating.dart';
import '../models/provider_model.dart';

// ── Providers ─────────────────────────────────────────────────────────────────
final providerPublicProvider = FutureProvider.family<ProviderModel, String>((ref, id) async {
  final res = await ApiClient.dio.get('/providers/$id');
  final data = res.data['data'] ?? res.data;
  return ProviderModel.fromJson(data['prestador'] ?? data);
});

final _providerServicesProvider = FutureProvider.family<List<Map<String, dynamic>>, String>((ref, id) async {
  final res = await ApiClient.dio.get('/services', queryParameters: {'prestador_id': id});
  final data = res.data['data'] ?? res.data;
  return ((data['services'] ?? data) as List).cast<Map<String, dynamic>>();
});

final _providerReviewsProvider = FutureProvider.family<Map<String, dynamic>, String>((ref, id) async {
  final res = await ApiClient.dio.get('/reviews/provider/$id');
  return (res.data['data'] ?? res.data) as Map<String, dynamic>;
});

// ── Screen ────────────────────────────────────────────────────────────────────
class ProviderProfileScreen extends ConsumerStatefulWidget {
  final String providerId;
  const ProviderProfileScreen({super.key, required this.providerId});

  @override
  ConsumerState<ProviderProfileScreen> createState() => _ProviderProfileScreenState();
}

class _ProviderProfileScreenState extends ConsumerState<ProviderProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final providerAsync = ref.watch(providerPublicProvider(widget.providerId));

    return Scaffold(
      backgroundColor: Colors.white,
      body: providerAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(child: Text('Erro: $e')),
        data: (provider) => _Body(
          provider: provider,
          tabController: _tab,
          providerId: widget.providerId,
        ),
      ),
    );
  }
}

// ── Main body ─────────────────────────────────────────────────────────────────
class _Body extends StatelessWidget {
  final ProviderModel provider;
  final TabController tabController;
  final String providerId;

  const _Body({required this.provider, required this.tabController, required this.providerId});

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;

    return Column(
      children: [
        Expanded(
          child: NestedScrollView(
            headerSliverBuilder: (ctx, _) => [
              // ── Dark header ─────────────────────────────────────────
              SliverToBoxAdapter(
                child: _DarkHeader(provider: provider, topPad: topPad),
              ),

              // ── Metrics ─────────────────────────────────────────────
              SliverToBoxAdapter(
                child: _MetricsRow(provider: provider),
              ),

              // ── Tab bar (sticky) ─────────────────────────────────────
              SliverPersistentHeader(
                pinned: true,
                delegate: _TabDelegate(
                  TabBar(
                    controller: tabController,
                    labelColor: AppColors.textPrimary,
                    unselectedLabelColor: AppColors.textTertiary,
                    indicatorColor: AppColors.primary,
                    indicatorWeight: 2,
                    dividerColor: AppColors.border,
                    labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    unselectedLabelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
                    tabs: const [
                      Tab(text: 'Serviços'),
                      Tab(text: 'Portfólio'),
                      Tab(text: 'Avaliações'),
                    ],
                  ),
                ),
              ),
            ],
            body: TabBarView(
              controller: tabController,
              children: [
                _ServicesTab(providerId: providerId),
                _PortfolioTab(),
                _ReviewsTab(providerId: providerId, avaliacao: provider.avaliacao),
              ],
            ),
          ),
        ),

        // ── CTA button ──────────────────────────────────────────────
        Container(
          padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
          color: Colors.white,
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: provider.isAtivo ? () => context.push('/client/requests/new') : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: provider.isAtivo ? AppColors.primary : AppColors.border,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                elevation: 0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    provider.isAtivo ? 'Solicitar serviço' : 'Prestador indisponível',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  if (provider.isAtivo) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Dark header ───────────────────────────────────────────────────────────────
class _DarkHeader extends StatelessWidget {
  final ProviderModel provider;
  final double topPad;

  const _DarkHeader({required this.provider, required this.topPad});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1C0B2E),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: topPad),

          // ── AppBar row ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Row(
              children: [
                _DarkBtn(icon: Icons.arrow_back_ios_new_rounded, onTap: () => context.pop()),
                const Expanded(
                  child: Text(
                    'Perfil profissional',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                ),
                _DarkBtn(icon: Icons.more_horiz_rounded, onTap: () => _showMenu(context)),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Avatar (left) + stars + rating ────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Avatar with verified badge
                Stack(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.5), width: 3),
                      ),
                      child: AppAvatar(name: provider.nome, imageUrl: provider.fotoPerfil, radius: 36),
                    ),
                    if (provider.isVerificado)
                      Positioned(
                        right: 2,
                        bottom: 2,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(color: Color(0xFF3B9EFF), shape: BoxShape.circle),
                          child: const Icon(Icons.check_rounded, size: 13, color: Colors.white),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 14),

                // Stars + rating
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: List.generate(5, (i) {
                        final filled = i < provider.avaliacao;
                        return Icon(
                          filled ? Icons.star_rounded : Icons.star_outline_rounded,
                          size: 18,
                          color: const Color(0xFFFFB800),
                        );
                      }),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          provider.avaliacao.toStringAsFixed(1),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                        Text(
                          ' · ${provider.totalAvaliacoes} avaliações',
                          style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.6)),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _showMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16), decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
            ListTile(leading: const Icon(Icons.share_outlined), title: const Text('Compartilhar perfil'), onTap: () => Navigator.pop(context)),
            ListTile(leading: const Icon(Icons.flag_outlined, color: AppColors.error), title: const Text('Denunciar', style: TextStyle(color: AppColors.error)), onTap: () => Navigator.pop(context)),
          ],
        ),
      ),
    );
  }
}

class _DarkBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _DarkBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }
}

// ── Metrics row ───────────────────────────────────────────────────────────────
class _MetricsRow extends StatelessWidget {
  final ProviderModel provider;
  const _MetricsRow({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Row(
        children: [
          _MetricBox(
            icon: Icons.emoji_events_outlined,
            value: '${provider.totalServicos}',
            label: 'serviços',
          ),
          _MetricDivider(),
          _MetricBox(
            icon: Icons.timer_outlined,
            value: provider.tempoRespostaLabel,
            label: 'resp. média',
          ),
          _MetricDivider(),
          _MetricBox(
            icon: Icons.remove_circle_outline_rounded,
            value: '${(provider.taxaCancelamento * 100).toStringAsFixed(0)}%',
            label: 'cancelam.',
          ),
        ],
      ),
    );
  }
}

class _MetricBox extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _MetricBox({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: AppColors.textSecondary),
          const SizedBox(height: 5),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _MetricDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 44, color: AppColors.border);
  }
}

// ── Tab delegate ──────────────────────────────────────────────────────────────
class _TabDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tab;
  const _TabDelegate(this.tab);

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.white,
      child: tab,
    );
  }

  @override
  double get maxExtent => tab.preferredSize.height;
  @override
  double get minExtent => tab.preferredSize.height;
  @override
  bool shouldRebuild(_TabDelegate old) => tab != old.tab;
}

// ── Services tab ──────────────────────────────────────────────────────────────
class _ServicesTab extends ConsumerWidget {
  final String providerId;
  const _ServicesTab({required this.providerId});

  // Demo services shown when API is empty
  static final _demos = [
    {'titulo': 'Instalação de chuveiro elétrico', 'descricao': 'Padrão de tomada 32A, troca completa', 'preco_base': 89.0, 'duracao': '1h'},
    {'titulo': 'Reparo geral elétrico', 'descricao': 'Visita técnica + diagnóstico', 'preco_base': 120.0, 'duracao': 'até 2h'},
    {'titulo': 'Instalação de ar-condicionado split', 'descricao': 'Frigorífico até 12.000 BTUs', 'preco_base': 380.0, 'duracao': '3h'},
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_providerServicesProvider(providerId));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2)),
      error: (_, _) => _list(_demos),
      data: (services) => _list(services.isEmpty ? _demos : services),
    );
  }

  Widget _list(List<Map<String, dynamic>> items) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) => _ServiceCard(service: items[i]),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final Map<String, dynamic> service;
  const _ServiceCard({required this.service});

  @override
  Widget build(BuildContext context) {
    final price = (service['preco_base'] ?? service['preco'] ?? 0) as num;
    final duration = service['duracao'] ?? service['tempo_estimado'] ?? '1h';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Row(
        children: [
          // Icon box (cream/beige with amber lightning bolt)
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3DC),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.bolt_rounded, color: Color(0xFFFFB800), size: 26),
          ),
          const SizedBox(width: 12),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service['titulo'] ?? '',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  service['descricao'] ?? '',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      'R\$ ${price.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A)),
                    ),
                    Text(
                      ' · $duration',
                      style: const TextStyle(fontSize: 12, color: AppColors.textTertiary),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textTertiary, size: 20),
        ],
      ),
    );
  }
}

// ── Portfolio tab ─────────────────────────────────────────────────────────────
class _PortfolioTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
              child: const Icon(Icons.photo_library_outlined, size: 32, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            const Text('Portfólio em breve', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text('O prestador ainda não adicionou fotos do seu trabalho.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

// ── Reviews tab ───────────────────────────────────────────────────────────────
class _ReviewsTab extends ConsumerWidget {
  final String providerId;
  final double avaliacao;
  const _ReviewsTab({required this.providerId, required this.avaliacao});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_providerReviewsProvider(providerId));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2)),
      error: (_, _) => const Center(child: Text('Erro ao carregar avaliações')),
      data: (data) {
        final reviews = (data['reviews'] as List?) ?? [];
        final summary = data['summary'] as Map<String, dynamic>?;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: [
            if (summary != null) _ReviewSummary(summary: summary, avaliacao: avaliacao),
            const SizedBox(height: 16),
            if (reviews.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 64, height: 64, decoration: BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle), child: const Icon(Icons.star_outline_rounded, size: 28, color: AppColors.primary)),
                      const SizedBox(height: 12),
                      const Text('Nenhuma avaliação ainda', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      const Text('Seja o primeiro a avaliar este prestador!', style: TextStyle(color: AppColors.textSecondary, fontSize: 13), textAlign: TextAlign.center),
                    ],
                  ),
                ),
              )
            else
              ...reviews.map((r) => _ReviewItem(review: r as Map<String, dynamic>)),
          ],
        );
      },
    );
  }
}

class _ReviewSummary extends StatelessWidget {
  final Map<String, dynamic> summary;
  final double avaliacao;
  const _ReviewSummary({required this.summary, required this.avaliacao});

  @override
  Widget build(BuildContext context) {
    final dist = summary['distribuicao_notas'] as Map<String, dynamic>? ?? {};
    final total = (summary['total'] as int?) ?? 1;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFEEEEEE))),
      child: Row(
        children: [
          Column(
            children: [
              Text(avaliacao.toStringAsFixed(1), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800)),
              StarRating(rating: avaliacao, size: 16),
              const SizedBox(height: 4),
              Text('${summary['total'] ?? 0} avaliações', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              children: List.generate(5, (i) {
                final star = 5 - i;
                final count = (dist[star.toString()] as int?) ?? 0;
                final pct = total > 0 ? count / total : 0.0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Text('$star', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      const SizedBox(width: 4),
                      const Icon(Icons.star_rounded, size: 11, color: Color(0xFFFFB800)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: pct,
                            backgroundColor: AppColors.border,
                            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                            minHeight: 6,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewItem extends StatelessWidget {
  final Map<String, dynamic> review;
  const _ReviewItem({required this.review});

  @override
  Widget build(BuildContext context) {
    final avaliador = review['avaliador'] as Map<String, dynamic>?;
    final nota = (review['nota'] ?? 5) as int;
    final criadoEm = review['criado_em'] != null ? DateTime.tryParse(review['criado_em']) : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppAvatar(name: avaliador?['nome'] ?? 'U', imageUrl: avaliador?['foto_perfil'], radius: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(avaliador?['nome'] ?? 'Usuário', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    if (criadoEm != null)
                      Text(AppFormatters.timeAgo(criadoEm), style: const TextStyle(fontSize: 11, color: AppColors.textTertiary)),
                  ],
                ),
              ),
              Row(
                children: List.generate(5, (i) => Icon(
                  i < nota ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: 14,
                  color: const Color(0xFFFFB800),
                )),
              ),
            ],
          ),
          if (review['comentario'] != null) ...[
            const SizedBox(height: 8),
            Text(review['comentario'], style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4)),
          ],
        ],
      ),
    );
  }
}
