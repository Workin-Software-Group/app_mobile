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

class ClientHomeScreen extends ConsumerStatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  ConsumerState<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends ConsumerState<ClientHomeScreen> {
  int _selectedCat = 0;

  static const _cats = [
    ('⚡', 'Elétrica'),
    ('🔧', 'Encanador'),
    ('🏠', 'Reformas'),
    ('🧹', 'Limpeza'),
    ('🎨', 'Pintura'),
    ('❄️', 'Ar-cond.'),
  ];

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final homeAsync = ref.watch(clientHomeProvider);
    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: const Color(0xFFEDE8DC),
      body: Stack(
        children: [
          // ── MAP BACKGROUND ────────────────────────────────────────
          const Positioned.fill(child: _MapBackground()),

          // ── MAIN CONTENT ──────────────────────────────────────────
          Column(
            children: [
              SizedBox(height: topPad),

              // ── Top bar: menu + search + avatar ──────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: Row(
                  children: [
                    // Hamburger
                    _IconBtn(icon: Icons.menu_rounded, onTap: () {}),
                    const SizedBox(width: 10),
                    // Search bar
                    Expanded(
                      child: GestureDetector(
                        onTap: () => context.push('/search'),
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
                                Icons.search_rounded,
                                size: 18,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'O que você precisa hoje?',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade400,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.tune_rounded,
                                size: 16,
                                color: Colors.grey.shade400,
                              ),
                            ],
                          ),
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

              // ── Category chips (dark style) ───────────────────────
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  itemCount: _cats.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final selected = _selectedCat == i;
                    return GestureDetector(
                      onTap: () {
                        setState(() => _selectedCat = i);
                        context.push('/search?q=${_cats[i].$2}');
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : const Color(0xFF1C1C1E),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.18),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          '${_cats[i].$1} ${_cats[i].$2}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    );
                  },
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
            loading: () => const _DraggableBottomPanel(
              providers: [],
              activeOrders: [],
              proposals: 0,
            ),
            error: (_, _) => const _DraggableBottomPanel(
              providers: [],
              activeOrders: [],
              proposals: 0,
            ),
            data: (d) => _DraggableBottomPanel(
              providers: d.featuredProviders,
              activeOrders: d.activeOrders,
              proposals: d.pendingProposals.length,
            ),
          ),
        ],
      ),
    );
  }

  String _initials(String nome) {
    final parts = nome.trim().split(' ');
    if (parts.length >= 2)
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    return nome.substring(0, nome.length.clamp(0, 2)).toUpperCase();
  }
}

// ── Icon button ───────────────────────────────────────────────────────────────
class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _IconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: 20, color: AppColors.textPrimary),
      ),
    );
  }
}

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
class _DraggableBottomPanel extends StatefulWidget {
  final List<ProviderModel> providers;
  final List<OrderModel> activeOrders;
  final int proposals;

  const _DraggableBottomPanel({
    required this.providers,
    required this.activeOrders,
    required this.proposals,
  });

  @override
  State<_DraggableBottomPanel> createState() => _DraggableBottomPanelState();
}

class _DraggableBottomPanelState extends State<_DraggableBottomPanel> {
  static const double _collapsedHeight = 82;
  static const double _baseExpandedHeight = 270;

  double _hiddenOffset = 0;
  bool _isDragging = false;

  double get _expandedHeight =>
      _baseExpandedHeight + (widget.proposals > 0 ? 56 : 0);
  double get _maxHiddenOffset => _expandedHeight - _collapsedHeight;

  void _handleDragUpdate(DragUpdateDetails details) {
    setState(() {
      _isDragging = true;
      _hiddenOffset = (_hiddenOffset + details.delta.dy)
          .clamp(0, _maxHiddenOffset)
          .toDouble();
    });
  }

  void _handleDragEnd(DragEndDetails details) {
    final shouldCollapse =
        details.velocity.pixelsPerSecond.dy > 350 ||
        _hiddenOffset > _maxHiddenOffset / 2;
    setState(() {
      _isDragging = false;
      _hiddenOffset = shouldCollapse ? _maxHiddenOffset : 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedPositioned(
      duration: _isDragging ? Duration.zero : const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      left: 0,
      right: 0,
      bottom: -_hiddenOffset,
      height: _expandedHeight,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onVerticalDragUpdate: _handleDragUpdate,
        onVerticalDragEnd: _handleDragEnd,
        child: _BottomPanelContent(
          providers: widget.providers,
          activeOrders: widget.activeOrders,
          proposals: widget.proposals,
        ),
      ),
    );
  }
}

class _BottomPanelContent extends StatelessWidget {
  final List<ProviderModel> providers;
  final List<OrderModel> activeOrders;
  final int proposals;

  const _BottomPanelContent({
    required this.providers,
    required this.activeOrders,
    required this.proposals,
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
      child: Column(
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
                            '${providers.isNotEmpty ? providers.length : 12} prestadores ativos · raio 3 km',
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

          // Proposals banner
          if (proposals > 0) _ProposalsBanner(count: proposals),

          // Provider cards
          Expanded(
            child: providers.isEmpty
                ? const _DemoProviderList()
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    itemCount: providers.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, i) =>
                        _ProviderCard(provider: providers[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Demo provider list (when API returns empty) ────────────────────────────────
class _DemoProviderList extends StatelessWidget {
  const _DemoProviderList();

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
class _MapBackground extends StatelessWidget {
  const _MapBackground();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Stack(
      children: [
        // Base map color
        Container(color: const Color(0xFFEAE4D6)),
        // Road painter
        CustomPaint(painter: _MapPainter(), size: Size.infinite),

        // Price markers
        Positioned(
          top: size.height * 0.28,
          left: 50,
          child: _PriceMarker('R\$ 120'),
        ),
        Positioned(
          top: size.height * 0.36,
          right: 60,
          child: _PriceMarker('R\$ 240'),
        ),

        // Provider avatars on map
        Positioned(
          top: size.height * 0.27,
          left: 44,
          child: _MapAvatar('CM', const Color(0xFF8A05BE)),
        ),
        Positioned(
          top: size.height * 0.35,
          right: 54,
          child: _MapAvatar('ML', const Color(0xFF1ABC9C)),
        ),
      ],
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

class _PriceMarker extends StatelessWidget {
  final String price;
  const _PriceMarker(this.price);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        price,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Color(0xFF1A1A1A),
        ),
      ),
    );
  }
}

class _MapAvatar extends StatelessWidget {
  final String initials;
  final Color color;
  const _MapAvatar(this.initials, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 6,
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
    );
  }
}
