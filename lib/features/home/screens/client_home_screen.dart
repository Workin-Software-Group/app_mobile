import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../discovery/services/search_ia_service.dart';
import '../../orders/models/order_model.dart';
import '../../discovery/models/provider_model.dart';
import '../providers/home_provider.dart';
import '../services/platform_settings_service.dart';
import 'map_screen.dart';

class ClientHomeScreen extends ConsumerStatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  ConsumerState<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends ConsumerState<ClientHomeScreen> {
  late final TextEditingController _searchCtrl;
  final SearchIAService _searchIAService = const SearchIAService();
  String _searchQuery = '';
  String _aiPreview = '';
  bool _isAiPreviewLoading = false;
  bool _hasAiProviderResult = false;
  Timer? _aiPreviewDebounce;
  int _aiPreviewRequestId = 0;
  List<ProviderModel> _latestProviders = const [];
  List<ProviderModel> _aiProviders = const [];
  double _radiusKm = 5;
  PlatformSettings _platformSettings = const PlatformSettings();

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController();
    _searchCtrl.addListener(_onSearchChanged);
    _loadPlatformSettings();
  }

  @override
  void dispose() {
    _aiPreviewDebounce?.cancel();
    _searchCtrl.removeListener(_onSearchChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final homeAsync = ref.watch(clientHomeProvider);
    final allProviders = homeAsync.maybeWhen(
      data: (data) => data.featuredProviders,
      orElse: () => const <ProviderModel>[],
    );
    _latestProviders = allProviders;
    final filteredProviders = _filterProviders(allProviders, _searchQuery);
    final shouldUseAiProviders =
        _searchQuery.length >= 3 &&
        (_hasAiProviderResult || _aiProviders.isNotEmpty);
    final visibleProviders = shouldUseAiProviders
        ? _aiProviders
        : filteredProviders;
    final providersInRadius = _providersInsideRadius(visibleProviders);
    final categories = _categoriesFromProviders(visibleProviders);
    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, topPad + 10, 16, 0),
                child: _MapSearchControls(
                  controller: _searchCtrl,
                  onAiSearch: _openAiSearch,
                  onOpenFilters: () => context.push('/search?filters=1'),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: _AiProviderPreviewCard(
                query: _searchQuery,
                providers: shouldUseAiProviders
                    ? _aiProviders
                    : filteredProviders,
                summary: _aiPreview,
                isLoading: _isAiPreviewLoading,
                onProviderTap: (provider) => context.push(
                  '/providers/${Uri.encodeComponent(provider.id)}',
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: homeAsync.when(
                loading: () => const SizedBox(height: 12),
                error: (_, _) => const SizedBox(height: 12),
                data: (d) => Column(
                  children: [
                    if (d.pendingProposals.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                        child: _ProposalsBanner(
                          count: d.pendingProposals.length,
                        ),
                      ),
                    if (d.activeOrders.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: _ActiveOsBanner(order: d.activeOrders.first),
                      ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: _RadiusMapBlock(
                  radiusKm: _radiusKm,
                  providers: providersInRadius,
                  totalProviders: visibleProviders.length,
                  onRadiusChanged: (value) => setState(() => _radiusKm = value),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                child: _CategorySection(categories: categories),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 0, 24),
                child: _NearbyProvidersSection(providers: providersInRadius),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onSearchChanged() {
    final nextQuery = _searchCtrl.text.trim();
    if (nextQuery == _searchQuery) return;
    setState(() => _searchQuery = nextQuery);
    _scheduleAiPreview(nextQuery);
  }

  Future<void> _loadPlatformSettings() async {
    try {
      final settings = await PlatformSettingsService().load();
      if (!mounted) return;
      setState(() => _platformSettings = settings);
    } catch (erro, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: erro,
          stack: stackTrace,
          library: 'home',
          context: ErrorDescription('ao carregar configuracoes da home'),
        ),
      );
    }
  }

  void _scheduleAiPreview(String query) {
    _aiPreviewDebounce?.cancel();
    final requestId = ++_aiPreviewRequestId;
    final term = query.trim();
    if (term.length < 3) {
      setState(() {
        _aiPreview = '';
        _aiProviders = const [];
        _isAiPreviewLoading = false;
        _hasAiProviderResult = false;
      });
      return;
    }

    setState(() => _isAiPreviewLoading = true);
    _aiPreviewDebounce = Timer(const Duration(milliseconds: 650), () {
      _loadAiPreview(term, requestId);
    });
  }

  Future<void> _loadAiPreview(String query, int requestId) async {
    try {
      final result = await _searchIAService.searchProviders(
        sessionId: 'client-home-search-preview',
        message: query,
      );
      if (!mounted || requestId != _aiPreviewRequestId) return;
      setState(() {
        _aiProviders = result.providers;
        _hasAiProviderResult = true;
        _aiPreview = result.response.trim().isEmpty
            ? _fallbackAiPreview(query, result.providers)
            : result.response.trim();
        _isAiPreviewLoading = false;
      });
    } catch (_) {
      if (!mounted || requestId != _aiPreviewRequestId) return;
      final fallbackProviders = _filterProviders(
        _latestProviders,
        query,
      ).take(3).toList();
      setState(() {
        _aiProviders = fallbackProviders;
        _hasAiProviderResult = true;
        _aiPreview = _fallbackAiPreview(query, fallbackProviders);
        _isAiPreviewLoading = false;
      });
    }
  }

  String _fallbackAiPreview(String query, List<ProviderModel> providers) {
    if (providers.isEmpty) {
      return 'Ainda nao encontrei prestadores com esse perfil. Tente descrever o servico de outro jeito.';
    }
    final best = providers.first;
    final category = best.categorias.isNotEmpty
        ? best.categorias.first
        : 'servico solicitado';
    return 'Para "$query", ${best.nome} parece uma boa opcao em $category, com nota ${best.avaliacao.toStringAsFixed(1)} e ${best.totalServicos} servicos realizados.';
  }

  void _openAiSearch() {
    final query = _searchCtrl.text.trim();
    FocusScope.of(context).unfocus();
    if (query.isEmpty) {
      context.push('/search?ia=1');
      return;
    }
    context.push('/search?ia=1&q=${Uri.encodeQueryComponent(query)}');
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

  List<ProviderModel> _providersInsideRadius(List<ProviderModel> providers) {
    return providers.where((provider) {
      final distance = provider.distanciaKm;
      return distance == null || distance <= _radiusKm;
    }).toList();
  }

  List<_HomeCategory> _categoriesFromProviders(List<ProviderModel> providers) {
    final counts = <String, int>{};
    for (final provider in providers) {
      for (final category in provider.categorias) {
        final name = category.trim();
        if (name.isEmpty) continue;
        counts[name] = (counts[name] ?? 0) + 1;
      }
    }

    final entries = counts.entries.toList()
      ..sort((a, b) {
        final countOrder = b.value.compareTo(a.value);
        if (countOrder != 0) return countOrder;
        return a.key.compareTo(b.key);
      });

    return _applyCategorySettings([
      for (final entry in entries)
        _HomeCategory(name: entry.key, providersCount: entry.value),
    ]);
  }

  List<_HomeCategory> _applyCategorySettings(List<_HomeCategory> categories) {
    final merged = _mergeWithFallbackCategories(categories);
    final preferred = _platformSettings.firstCategory?.toLowerCase();

    if (preferred != null && preferred.isNotEmpty) {
      final preferredIndex = merged.indexWhere(
        (category) => category.name.toLowerCase() == preferred,
      );
      if (preferredIndex > 0) {
        final selected = merged.removeAt(preferredIndex);
        merged.insert(0, selected);
      }
    }

    return merged.take(_platformSettings.visibleCategories).toList();
  }

  List<_HomeCategory> _mergeWithFallbackCategories(
    List<_HomeCategory> categories,
  ) {
    final merged = <_HomeCategory>[...categories];
    final names = categories
        .map((category) => category.name.toLowerCase())
        .toSet();

    for (final fallback in PlatformSettingsService.defaultCategories) {
      if (names.add(fallback.toLowerCase())) {
        merged.add(_HomeCategory(name: fallback, providersCount: 0));
      }
    }

    return merged;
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

class _HomeCategory {
  final String name;
  final int providersCount;

  const _HomeCategory({required this.name, required this.providersCount});
}

class _RadiusMapBlock extends StatelessWidget {
  final double radiusKm;
  final List<ProviderModel> providers;
  final int totalProviders;
  final ValueChanged<double> onRadiusChanged;

  const _RadiusMapBlock({
    required this.radiusKm,
    required this.providers,
    required this.totalProviders,
    required this.onRadiusChanged,
  });

  @override
  Widget build(BuildContext context) {
    final count = providers.length;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.radar_rounded,
                    color: AppColors.primary,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Seu raio de busca',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        count == 0
                            ? 'Nenhum prestador dentro de ${radiusKm.round()} km'
                            : '$count de $totalProviders dentro de ${radiusKm.round()} km',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: count == 0
                              ? AppColors.textSecondary
                              : AppColors.success,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => _showExpandedMap(context, count),
                  tooltip: 'Expandir mapa',
                  icon: const Icon(
                    Icons.open_in_full_rounded,
                    color: AppColors.textPrimary,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 190,
            child: Stack(
              children: [
                Positioned.fill(
                  child: MapScreen(
                    providers: const [],
                    embedded: true,
                    showFallbackMarkers: false,
                    radiusKm: radiusKm,
                    showRadiusCircle: true,
                    showProviderMarkers: false,
                    showUserLocationMarker: true,
                  ),
                ),
                if (count == 0)
                  Positioned.fill(
                    child: Container(
                      color: Colors.white.withValues(alpha: 0.72),
                      child: const Center(
                        child: Text(
                          'Ajuste o raio para encontrar prestadores',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Row(
              children: [
                const Icon(
                  Icons.social_distance_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Text(
                  '${radiusKm.round()} km',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Expanded(
                  child: Slider(
                    value: radiusKm,
                    min: 1,
                    max: 20,
                    divisions: 19,
                    activeColor: AppColors.primary,
                    inactiveColor: AppColors.primaryLight,
                    onChanged: onRadiusChanged,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showExpandedMap(BuildContext context, int count) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final height = MediaQuery.of(context).size.height * 0.76;
        return SafeArea(
          child: Container(
            height: height,
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(22),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 8, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Seu raio de busca',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              count == 0
                                  ? '${radiusKm.round()} km configurados'
                                  : '$count prestador${count == 1 ? '' : 'es'} dentro de ${radiusKm.round()} km',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        tooltip: 'Fechar',
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: MapScreen(
                    providers: const [],
                    embedded: true,
                    showFallbackMarkers: false,
                    radiusKm: radiusKm,
                    showRadiusCircle: true,
                    showProviderMarkers: false,
                    showUserLocationMarker: true,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CategorySection extends StatelessWidget {
  final List<_HomeCategory> categories;

  const _CategorySection({required this.categories});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Categorias',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            TextButton(
              onPressed: () => context.push('/search?filters=1'),
              child: const Text('Ver tudo'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 72,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final category = categories[index];
              return _CategoryTile(category: category);
            },
          ),
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final _HomeCategory category;

  const _CategoryTile({required this.category});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.push(
          '/search?categoria=${Uri.encodeQueryComponent(category.name)}',
        ),
        child: Ink(
          width: 172,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _categoryColor(category.name).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _categoryIcon(category.name),
                  color: _categoryColor(category.name),
                  size: 17,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      category.providersCount == 0
                          ? 'Buscar'
                          : '${category.providersCount} ativos',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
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

  static IconData _categoryIcon(String name) {
    final normalized = name.toLowerCase();
    if (normalized.contains('eletri')) return Icons.electrical_services_rounded;
    if (normalized.contains('encan') || normalized.contains('hidra')) {
      return Icons.plumbing_rounded;
    }
    if (normalized.contains('limp')) return Icons.cleaning_services_rounded;
    if (normalized.contains('pint')) return Icons.format_paint_rounded;
    if (normalized.contains('marcen') || normalized.contains('mont')) {
      return Icons.chair_rounded;
    }
    if (normalized.contains('jardin')) return Icons.grass_rounded;
    if (normalized.contains('ar-cond') || normalized.contains('ar cond')) {
      return Icons.ac_unit_rounded;
    }
    if (normalized.contains('chave')) return Icons.key_rounded;
    if (normalized.contains('inform')) return Icons.computer_rounded;
    if (normalized.contains('dedet')) return Icons.pest_control_rounded;
    if (normalized.contains('reform') || normalized.contains('obra')) {
      return Icons.handyman_rounded;
    }
    return Icons.home_repair_service_rounded;
  }

  static Color _categoryColor(String name) {
    final colors = [
      AppColors.primary,
      AppColors.info,
      AppColors.success,
      AppColors.warning,
      const Color(0xFFB33771),
      const Color(0xFF16A085),
    ];
    return colors[name.hashCode.abs() % colors.length];
  }
}

class _NearbyProvidersSection extends StatelessWidget {
  final List<ProviderModel> providers;

  const _NearbyProvidersSection({required this.providers});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Encontrados no raio',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.push('/search'),
                child: const Text('Ver lista'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 184,
          child: providers.isEmpty
              ? const _EmptyProviderList()
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(right: 16),
                  itemCount: providers.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => _ProviderCard(provider: providers[i]),
                ),
        ),
      ],
    );
  }
}

class _MapSearchControls extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onAiSearch;
  final VoidCallback onOpenFilters;

  const _MapSearchControls({
    required this.controller,
    required this.onAiSearch,
    required this.onOpenFilters,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _MapCircleAction(
          onTap: onAiSearch,
          child: const Icon(
            Icons.auto_awesome_rounded,
            size: 21,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: 'Descreva o servico que precisa',
                hintStyle: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                suffixIcon: IconButton(
                  onPressed: onAiSearch,
                  icon: const Icon(
                    Icons.send_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  tooltip: 'Enviar busca',
                ),
                suffixIconConstraints: const BoxConstraints(
                  minWidth: 42,
                  minHeight: 42,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
              onSubmitted: (_) => FocusScope.of(context).unfocus(),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _MapCircleAction(
          onTap: onOpenFilters,
          child: const Icon(
            Icons.tune_rounded,
            size: 21,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _MapCircleAction extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;

  const _MapCircleAction({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Ink(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _AiProviderPreviewCard extends StatelessWidget {
  final String query;
  final List<ProviderModel> providers;
  final String summary;
  final bool isLoading;
  final ValueChanged<ProviderModel> onProviderTap;

  const _AiProviderPreviewCard({
    required this.query,
    required this.providers,
    required this.summary,
    required this.isLoading,
    required this.onProviderTap,
  });

  @override
  Widget build(BuildContext context) {
    if (query.trim().length < 3) return const SizedBox.shrink();

    final visibleProviders = providers.take(3).toList();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.primary,
                  size: 17,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Encontrado pela IA',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (isLoading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            isLoading && summary.isEmpty
                ? 'Analisando prestadores para "$query"...'
                : summary,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
              height: 1.35,
            ),
          ),
          if (visibleProviders.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...visibleProviders.map(
              (provider) => _AiProviderSuggestionTile(
                provider: provider,
                onTap: () => onProviderTap(provider),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AiProviderSuggestionTile extends StatelessWidget {
  final ProviderModel provider;
  final VoidCallback onTap;

  const _AiProviderSuggestionTile({
    required this.provider,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final subtitleParts = [
      if (provider.categorias.isNotEmpty) provider.categorias.first,
      if (provider.distanciaLabel.isNotEmpty) provider.distanciaLabel,
      if (provider.precoFrom != null)
        'a partir de ${AppFormatters.currency(provider.precoFrom!)}',
    ];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              AppAvatar(
                name: provider.nome,
                imageUrl: provider.fotoPerfil,
                radius: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      provider.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitleParts.isEmpty
                          ? 'Perfil recomendado para essa busca'
                          : subtitleParts.join(' - '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.star_rounded,
                    color: Color(0xFFFFB020),
                    size: 16,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    provider.avaliacao.toStringAsFixed(1),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
                      imageUrl: marker.imageUrl,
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
          price: _providerMapLabel(visibleProviders[i]),
          imageUrl: visibleProviders[i].fotoPerfil,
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

  String _providerMapLabel(ProviderModel provider) {
    if (provider.categorias.isNotEmpty) return provider.categorias.first;
    if (provider.precoFrom != null) {
      return AppFormatters.currency(provider.precoFrom!);
    }
    if (provider.distanciaLabel.isNotEmpty) return provider.distanciaLabel;
    return provider.nome.split(' ').first;
  }
}

class _MapMarkerData {
  final ProviderModel? provider;
  final String initials;
  final String price;
  final String? imageUrl;
  final Offset offset;
  final Color color;

  const _MapMarkerData({
    required this.provider,
    required this.initials,
    required this.price,
    this.imageUrl,
    required this.offset,
    required this.color,
  });

  const _MapMarkerData.demo({
    required this.initials,
    required this.price,
    required Offset offsetFactor,
    required this.color,
  }) : provider = null,
       imageUrl = null,
       offset = offsetFactor;

  _MapMarkerData resolve(Size size) {
    return _MapMarkerData(
      provider: provider,
      initials: initials,
      price: price,
      imageUrl: imageUrl,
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
  final String? imageUrl;
  final Color color;

  const _MapProviderMarker({
    required this.provider,
    required this.initials,
    required this.price,
    this.imageUrl,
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
                constraints: const BoxConstraints(minWidth: 84, maxWidth: 112),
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
                  price.isEmpty
                      ? provider?.nome.split(' ').first ?? 'Disponivel'
                      : price,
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
              child: ClipOval(
                child: AppAvatar(
                  name: provider?.nome ?? initials,
                  imageUrl: imageUrl ?? provider?.fotoPerfil,
                  radius: 17,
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
