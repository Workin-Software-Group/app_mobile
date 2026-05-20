import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../auth/providers/auth_provider.dart';
import '../../orders/models/order_model.dart';
import '../../discovery/models/provider_model.dart';
import '../providers/home_provider.dart';
import 'map_screen.dart';

class ClientHomeScreen extends ConsumerStatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  ConsumerState<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends ConsumerState<ClientHomeScreen> {
  late final TextEditingController _searchCtrl;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController();
    _searchCtrl.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchCtrl.removeListener(_onSearchChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final homeAsync = ref.watch(clientHomeProvider);
    final allProviders = homeAsync.maybeWhen(
      data: (data) => data.featuredProviders,
      orElse: () => const <ProviderModel>[],
    );
    final filteredProviders = _filterProviders(allProviders, _searchQuery);
    final hasSearch = _searchQuery.trim().isNotEmpty;
    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: const Color(0xFFEDE8DC),
      body: Stack(
        children: [
          // ── MAP BACKGROUND ────────────────────────────────────────
          Positioned.fill(
            child: MapScreen(
              providers: filteredProviders,
              embedded: true,
              showFallbackMarkers: !hasSearch,
            ),
          ),

          // ── MAIN CONTENT ──────────────────────────────────────────
          Column(
            children: [
              SizedBox(height: topPad),

              // ── Top bar: menu + search + avatar ──────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: Row(
                  children: [
                    // Search bar
                    Expanded(
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 20,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _searchCtrl,
                                textInputAction: TextInputAction.search,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w500,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'O que voce precisa hoje?',
                                  hintStyle: TextStyle(
                                    fontSize: 13,
                                    color: const Color.fromARGB(
                                      255,
                                      32,
                                      32,
                                      32,
                                    ),
                                  ),
                                  border: InputBorder.none,
                                  isDense: true,
                                ),
                                onSubmitted: (_) =>
                                    FocusScope.of(context).unfocus(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => context.push('/search?filters=1'),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.tune_rounded,
                          size: 21,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Avatar
                    GestureDetector(
                      onTap: () => context.push('/profile'),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.4),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            _initials(user?.nome ?? 'U'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ── Active OS floating banner ────────────────────────
              homeAsync.when(
                loading: () => const SizedBox(),
                error: (_, _) => const SizedBox(),
                data: (d) => d.activeOrders.isNotEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: _ActiveOsBanner(order: d.activeOrders.first),
                      )
                    : const SizedBox(),
              ),

              const Spacer(),

              // ── Bottom panel ────────────────────────────────────
            ],
          ),
          homeAsync.when(
            loading: () => const _HomeBottomSheet(
              providers: [],
              activeOrders: [],
              proposals: 0,
            ),
            error: (_, _) => const _HomeBottomSheet(
              providers: [],
              activeOrders: [],
              proposals: 0,
            ),
            data: (d) => _HomeBottomSheet(
              providers: filteredProviders,
              activeOrders: d.activeOrders,
              proposals: d.pendingProposals.length,
              showDemoProviders: !hasSearch,
            ),
          ),
        ],
      ),
    );
  }

  String _initials(String nome) {
    final parts = nome.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return nome.substring(0, nome.length.clamp(0, 2)).toUpperCase();
  }

  void _onSearchChanged() {
    final nextQuery = _searchCtrl.text.trim();
    if (nextQuery == _searchQuery) return;
    setState(() => _searchQuery = nextQuery);
  }

  List<ProviderModel> _filterProviders(
    List<ProviderModel> providers,
    String query,
  ) {
    final term = _normalizeSearchText(query);
    if (term.isEmpty) return providers;
    return providers
        .where((provider) => _matchesProvider(provider, term))
        .toList();
  }

  bool _matchesProvider(ProviderModel provider, String term) {
    final searchable = [
      provider.nome,
      provider.descricao ?? '',
      provider.cidade ?? '',
      ...provider.categorias,
    ].join(' ');
    return _normalizeSearchText(searchable).contains(term);
  }

  String _normalizeSearchText(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[áàãâä]'), 'a')
        .replaceAll(RegExp(r'[éèêë]'), 'e')
        .replaceAll(RegExp(r'[íìîï]'), 'i')
        .replaceAll(RegExp(r'[óòõôö]'), 'o')
        .replaceAll(RegExp(r'[úùûü]'), 'u')
        .replaceAll('ç', 'c');
  }
}

// ── Icon button ───────────────────────────────────────────────────────────────
// ── Active OS banner (floating on map) ────────────────────────────────────────
class _ActiveOsBanner extends StatelessWidget {
  final OrderModel order;
  const _ActiveOsBanner({required this.order});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/client/orders/${order.id}'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C2E),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Purple icon
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.bolt_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.warning.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              AppFormatters.statusLabel(order.status),
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: AppColors.warning,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            order.codigoOs,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white38,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        order.servicoTitulo ?? 'Serviço em andamento',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white38,
                  size: 20,
                ),
              ],
            ),
            if (order.valorFinal > 0) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.success.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    '+ ${AppFormatters.currency(order.valorFinal)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Bottom panel ──────────────────────────────────────────────────────────────
class _HomeBottomSheet extends StatelessWidget {
  final List<ProviderModel> providers;
  final List<OrderModel> activeOrders;
  final int proposals;
  final bool showDemoProviders;

  const _HomeBottomSheet({
    required this.providers,
    required this.activeOrders,
    required this.proposals,
    this.showDemoProviders = true,
  });

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.18,
      minChildSize: 0.18,
      maxChildSize: 0.72,
      snap: true,
      snapSizes: const [0.18, 0.34, 0.72],
      builder: (context, scrollController) {
        return _BottomPanel(
          providers: providers,
          activeOrders: activeOrders,
          proposals: proposals,
          scrollController: scrollController,
          showDemoProviders: showDemoProviders,
        );
      },
    );
  }
}

class _BottomPanel extends StatelessWidget {
  final List<ProviderModel> providers;
  final List<OrderModel> activeOrders;
  final int proposals;
  final ScrollController scrollController;
  final bool showDemoProviders;

  const _BottomPanel({
    required this.providers,
    required this.activeOrders,
    required this.proposals,
    required this.scrollController,
    required this.showDemoProviders,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SingleChildScrollView(
        controller: scrollController,
        physics: const ClampingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 14),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Proposals banner
            if (proposals > 0) _ProposalsBanner(count: proposals),

            // Nearby header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Perto de você agora',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: AppColors.success,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${providers.isNotEmpty || !showDemoProviders ? providers.length : 12} prestadores ativos - raio 3 km',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.success,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => context.push('/search'),
                    child: const Text(
                      'Ver tudo →',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Provider cards
            SizedBox(
              height: 168,
              child: providers.isEmpty
                  ? showDemoProviders
                        ? _DemoProviderList()
                        : const _EmptyProviderList()
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      itemCount: providers.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (_, i) =>
                          _ProviderCard(provider: providers[i]),
                    ),
            ),

            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}

// ── Demo provider list (when API returns empty) ────────────────────────────────
class _DemoProviderList extends StatelessWidget {
  static const _demos = [
    _DemoProvider(
      initials: 'CM',
      color: Color(0xFF8A05BE),
      name: 'Carlos Mendes',
      profession: 'Eletricista',
      rating: 4.9,
      reviews: 128,
      distance: '1.2 km',
      price: 'R\$ 89',
    ),
    _DemoProvider(
      initials: 'ML',
      color: Color(0xFF1ABC9C),
      name: 'Mariana Lima',
      profession: 'Encanadora',
      rating: 5.0,
      reviews: 64,
      distance: '0.8 km',
      price: 'R\$ 120',
    ),
    _DemoProvider(
      initials: 'RS',
      color: Color(0xFF3498DB),
      name: 'Rafael Silva',
      profession: 'Reformas',
      rating: 4.7,
      reviews: 91,
      distance: '2.3 km',
      price: 'R\$ 150',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      itemCount: _demos.length,
      separatorBuilder: (_, _) => const SizedBox(width: 12),
      itemBuilder: (_, i) => _DemoProviderCard(demo: _demos[i]),
    );
  }
}

class _EmptyProviderList extends StatelessWidget {
  const _EmptyProviderList();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24),
        child: Text(
          'Nenhum prestador encontrado no mapa',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _DemoProvider {
  final String initials, color_, name, profession, distance, price;
  final Color color;
  final double rating;
  final int reviews;
  const _DemoProvider({
    required this.initials,
    required this.color,
    required this.name,
    required this.profession,
    required this.rating,
    required this.reviews,
    required this.distance,
    required this.price,
  }) : color_ = '';
}

class _DemoProviderCard extends StatelessWidget {
  final _DemoProvider demo;
  const _DemoProviderCard({required this.demo});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.push('/search'),
      child: Container(
        width: 170,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFEEEEEE)),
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
            // Avatar + name + profession
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: demo.color,
                  child: Text(
                    demo.initials,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        demo.name.split(' ').first,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        demo.profession,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Rating + distance
            Row(
              children: [
                const Icon(
                  Icons.star_rounded,
                  size: 13,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 2),
                Text(
                  '${demo.rating.toStringAsFixed(1)} ',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '(${demo.reviews})',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                ),
                const Spacer(),
                Text(
                  demo.distance,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const Spacer(),
            // Price + arrow
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'A PARTIR DE',
                      style: TextStyle(
                        fontSize: 9,
                        color: AppColors.textTertiary,
                        letterSpacing: 0.3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      demo.price,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Real provider card ─────────────────────────────────────────────────────────
class _ProviderCard extends StatelessWidget {
  final ProviderModel provider;
  const _ProviderCard({required this.provider});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.push('/providers/${provider.id}'),
      child: Container(
        width: 170,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFEEEEEE)),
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
            Row(
              children: [
                AppAvatar(
                  name: provider.nome,
                  imageUrl: provider.fotoPerfil,
                  radius: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        provider.nome.split(' ').first,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        provider.categorias.isNotEmpty
                            ? provider.categorias.first
                            : '',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.star_rounded,
                  size: 13,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 2),
                Text(
                  '${provider.avaliacao.toStringAsFixed(1)} ',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '(${provider.totalAvaliacoes})',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                ),
                const Spacer(),
                if (provider.distanciaKm != null)
                  Text(
                    provider.distanciaLabel,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'A PARTIR DE',
                      style: TextStyle(
                        fontSize: 9,
                        color: AppColors.textTertiary,
                        letterSpacing: 0.3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      provider.precoFrom != null
                          ? AppFormatters.currency(provider.precoFrom!)
                          : 'Consultar',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Proposals banner ───────────────────────────────────────────────────────────
class _ProposalsBanner extends StatelessWidget {
  final int count;
  const _ProposalsBanner({required this.count});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/client/orders'),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.pending_actions_rounded,
              color: AppColors.primary,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '$count proposta${count > 1 ? 's' : ''} aguardando sua resposta',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: AppColors.primary,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.primary,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Map background ────────────────────────────────────────────────────────────
class MapBackgroundLegacy extends StatelessWidget {
  final List<ProviderModel> providers;

  const MapBackgroundLegacy({super.key, required this.providers});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final markers = _markerData(providers, constraints.biggest);

        return InteractiveViewer(
          minScale: 1,
          maxScale: 1.7,
          boundaryMargin: const EdgeInsets.all(80),
          child: SizedBox(
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            child: Stack(
              children: [
                Container(color: const Color(0xFFEAE4D6)),
                CustomPaint(painter: _MapPainter(), size: Size.infinite),
                for (final marker in markers)
                  Positioned(
                    left: marker.offset.dx,
                    top: marker.offset.dy,
                    child: _MapProviderMarker(
                      provider: marker.provider,
                      initials: marker.initials,
                      price: marker.price,
                      color: marker.color,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<_MapMarkerData> _markerData(List<ProviderModel> providers, Size size) {
    final visibleProviders = providers.take(8).toList();
    if (visibleProviders.isEmpty) {
      return const [
        _MapMarkerData.demo(
          initials: 'CM',
          price: 'R\$ 120',
          offsetFactor: Offset(0.14, 0.32),
          color: Color(0xFF8A05BE),
        ),
        _MapMarkerData.demo(
          initials: 'ML',
          price: 'R\$ 95',
          offsetFactor: Offset(0.73, 0.43),
          color: Color(0xFF1ABC9C),
        ),
      ].map((marker) => marker.resolve(size)).toList();
    }

    const spots = [
      Offset(0.14, 0.32),
      Offset(0.73, 0.43),
      Offset(0.34, 0.55),
      Offset(0.62, 0.29),
      Offset(0.2, 0.66),
      Offset(0.78, 0.62),
      Offset(0.45, 0.39),
      Offset(0.54, 0.74),
    ];
    const colors = [
      Color(0xFF8A05BE),
      Color(0xFF1ABC9C),
      Color(0xFF3498DB),
      Color(0xFFE67E22),
      Color(0xFF2D7FF9),
      Color(0xFF16A085),
      Color(0xFFB33771),
      Color(0xFF34495E),
    ];

    return [
      for (var i = 0; i < visibleProviders.length; i++)
        _MapMarkerData(
          provider: visibleProviders[i],
          initials: _providerInitials(visibleProviders[i].nome),
          price: visibleProviders[i].precoFrom != null
              ? AppFormatters.currency(visibleProviders[i].precoFrom!)
              : visibleProviders[i].distanciaLabel,
          offset: Offset(
            (size.width * spots[i % spots.length].dx)
                .clamp(16, size.width - 92)
                .toDouble(),
            (size.height * spots[i % spots.length].dy)
                .clamp(120, size.height - 260)
                .toDouble(),
          ),
          color: colors[i % colors.length],
        ),
    ];
  }

  String _providerInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    if (parts.isEmpty) return 'PR';
    return parts.first
        .substring(0, parts.first.length.clamp(0, 2))
        .toUpperCase();
  }
}

class _MapMarkerData {
  final ProviderModel? provider;
  final String initials;
  final String price;
  final Offset offset;
  final Color color;

  const _MapMarkerData({
    required this.provider,
    required this.initials,
    required this.price,
    required this.offset,
    required this.color,
  });

  const _MapMarkerData.demo({
    required this.initials,
    required this.price,
    required Offset offsetFactor,
    required this.color,
  }) : provider = null,
       offset = offsetFactor;

  _MapMarkerData resolve(Size size) {
    return _MapMarkerData(
      provider: provider,
      initials: initials,
      price: price,
      offset: Offset(
        (size.width * offset.dx).clamp(16, size.width - 92).toDouble(),
        (size.height * offset.dy).clamp(120, size.height - 260).toDouble(),
      ),
      color: color,
    );
  }
}

class _MapProviderMarker extends StatelessWidget {
  final ProviderModel? provider;
  final String initials;
  final String price;
  final Color color;

  const _MapProviderMarker({
    required this.provider,
    required this.initials,
    required this.price,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: provider == null
          ? null
          : () => context.push('/providers/${provider!.id}'),
      child: SizedBox(
        width: 96,
        height: 38,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 18,
              top: 5,
              child: Container(
                constraints: const BoxConstraints(minWidth: 68, maxWidth: 78),
                padding: const EdgeInsets.fromLTRB(22, 6, 9, 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  price.isEmpty ? 'online' : price,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
              ),
            ),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 7,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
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

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final road = Paint()
      ..color = const Color(0xFFD4CDB8)
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.round;
    final thin = Paint()
      ..color = const Color(0xFFD4CDB8)
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(0, size.height * 0.42),
      Offset(size.width, size.height * 0.36),
      road,
    );
    canvas.drawLine(
      Offset(size.width * 0.38, 0),
      Offset(size.width * 0.44, size.height * 0.65),
      road,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.66),
      Offset(size.width * 0.65, size.height * 0.18),
      thin,
    );
    canvas.drawLine(
      Offset(size.width * 0.62, 0),
      Offset(size.width * 0.68, size.height * 0.5),
      thin,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.22),
      Offset(size.width * 0.38, size.height * 0.26),
      thin,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}
