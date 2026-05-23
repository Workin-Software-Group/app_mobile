import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_colors.dart';
import '../network/api_client.dart';
import '../widgets/skeleton.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../../features/discovery/models/provider_model.dart';

// ── Providers ──────────────────────────────────────────────────────────────

class SearchFilters {
  final List<String> categorias;
  final double minAvaliacao;
  final double precoMin;
  final double precoMax;
  final bool apenasVerificados;
  final bool disponivelHoje;
  final bool aceitaPix;
  final String orderBy;

  const SearchFilters({
    this.categorias = const [],
    this.minAvaliacao = 0,
    this.precoMin = 0,
    this.precoMax = 1000,
    this.apenasVerificados = false,
    this.disponivelHoje = false,
    this.aceitaPix = false,
    this.orderBy = 'relevancia',
  });

  int get activeCount {
    int c = 0;
    if (categorias.isNotEmpty) c++;
    if (minAvaliacao > 0) c++;
    if (precoMin > 0 || precoMax < 1000) c++;
    if (apenasVerificados) c++;
    if (aceitaPix) c++;
    return c;
  }

  SearchFilters copyWith({
    List<String>? categorias,
    double? minAvaliacao,
    double? precoMin,
    double? precoMax,
    bool? apenasVerificados,
    bool? disponivelHoje,
    bool? aceitaPix,
    String? orderBy,
  }) => SearchFilters(
    categorias: categorias ?? this.categorias,
    minAvaliacao: minAvaliacao ?? this.minAvaliacao,
    precoMin: precoMin ?? this.precoMin,
    precoMax: precoMax ?? this.precoMax,
    apenasVerificados: apenasVerificados ?? this.apenasVerificados,
    disponivelHoje: disponivelHoje ?? this.disponivelHoje,
    aceitaPix: aceitaPix ?? this.aceitaPix,
    orderBy: orderBy ?? this.orderBy,
  );
}

final _searchFiltersProvider = StateProvider<SearchFilters>(
  (ref) => const SearchFilters(),
);

final searchResultsProvider =
    FutureProvider.family<List<ProviderModel>, String>((ref, query) async {
      final filters = ref.watch(_searchFiltersProvider);
      final params = <String, dynamic>{
        'limit': 20,
        'order_by': filters.orderBy,
        if (query.isNotEmpty) 'q': query,
        if (filters.minAvaliacao > 0) 'min_avaliacao': filters.minAvaliacao,
      };
      final res = await ApiClient.dio.get(
        '/providers',
        queryParameters: params,
      );
      final data = res.data['data'] ?? res.data;
      final list = data is Map ? data['providers'] ?? data['data'] ?? [] : data;
      return (list as List<dynamic>)
          .map((e) => ProviderModel.fromJson(e as Map<String, dynamic>))
          .toList();
    });

// ── Tela principal ─────────────────────────────────────────────────────────

class SearchPlaceholderScreen extends ConsumerStatefulWidget {
  const SearchPlaceholderScreen({super.key});

  @override
  ConsumerState<SearchPlaceholderScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchPlaceholderScreen> {
  final _ctrl = TextEditingController();
  String _query = '';
  String _orderBy = 'relevancia';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted && v == _ctrl.text) setState(() => _query = v);
    });
  }

  void _openFilters() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FiltersSheet(
        initialFilters: ref.read(_searchFiltersProvider),
        categories: _categories,
        onApply: (f) {
          ref.read(_searchFiltersProvider.notifier).state = f;
          Navigator.pop(context);
        },
      ),
    );
  }

  List<Map<String, dynamic>> _categories = [];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final res = await ApiClient.dio.get('/categories');
      final data = res.data['data'] ?? res.data;
      final list = data is Map
          ? data['categories'] ?? data['data'] ?? []
          : data;
      setState(
        () =>
            _categories = (list as List<dynamic>).cast<Map<String, dynamic>>(),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(_searchFiltersProvider);
    final resultsAsync = ref.watch(searchResultsProvider(_query));
    final activeFilters = filters.activeCount;

    // Subtítulo dinâmico do app bar durante loading
    final isLoading = resultsAsync.isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ── App bar com subtítulo quando buscando ────
            if (isLoading)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                color: AppColors.surface,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Buscando...',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Text(
                      'encontrando os melhores perto de você',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

            // ── Search bar + filters (ocultos durante loading) ───
            if (!isLoading) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 16,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: TextField(
                          controller: _ctrl,
                          autofocus: true,
                          onChanged: _onChanged,
                          style: const TextStyle(fontSize: 14),
                          decoration: InputDecoration(
                            hintText: 'Buscar serviços e prestadores',
                            hintStyle: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textTertiary,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              size: 18,
                              color: AppColors.textTertiary,
                            ),
                            suffixIcon: _query.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                    ),
                                    onPressed: () {
                                      _ctrl.clear();
                                      setState(() => _query = '');
                                    },
                                  )
                                : null,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // ── Filter chips row ────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      // Botão Filtros
                      GestureDetector(
                        onTap: _openFilters,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: activeFilters > 0
                                ? AppColors.dark
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: activeFilters > 0
                                  ? AppColors.dark
                                  : AppColors.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.tune_rounded,
                                size: 14,
                                color: activeFilters > 0
                                    ? Colors.white
                                    : AppColors.textSecondary,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                activeFilters > 0
                                    ? 'Filtros · $activeFilters'
                                    : 'Filtros',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: activeFilters > 0
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Chips de filtros ativos
                      ...filters.categorias.map(
                        (c) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _FilterChip(
                            label: c,
                            onRemove: () {
                              ref
                                  .read(_searchFiltersProvider.notifier)
                                  .state = filters.copyWith(
                                categorias: filters.categorias
                                    .where((x) => x != c)
                                    .toList(),
                              );
                            },
                          ),
                        ),
                      ),
                      if (filters.minAvaliacao > 0)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _FilterChip(
                            label:
                                '★${filters.minAvaliacao.toStringAsFixed(0)}+',
                            onRemove: () =>
                                ref
                                    .read(_searchFiltersProvider.notifier)
                                    .state = filters.copyWith(
                                  minAvaliacao: 0,
                                ),
                          ),
                        ),
                      if (filters.aceitaPix)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _FilterChip(
                            label: 'Aceita PIX',
                            onRemove: () =>
                                ref
                                    .read(_searchFiltersProvider.notifier)
                                    .state = filters.copyWith(
                                  aceitaPix: false,
                                ),
                          ),
                        ),
                    ],
                  ),
                ),
              ), // fecha Padding filter chips
            ], // fim if (!isLoading)
            // ── Resultados ───────────────────────────────
            Expanded(
              child: resultsAsync.when(
                loading: () => const SearchLoadingSkeleton(),
                error: (e, _) => Center(
                  child: ErrorState(
                    title: 'Algo deu errado.',
                    subtitle:
                        'Não conseguimos carregar os prestadores agora. Verifique sua conexão e tente novamente.',
                    errorCode: e.toString().toUpperCase().contains('TIMEOUT')
                        ? 'NETWORK_TIMEOUT_408'
                        : 'CONNECTION_ERROR',
                    onRetry: () =>
                        ref.invalidate(searchResultsProvider(_query)),
                    onSupport: () {},
                  ),
                ),
                data: (providers) {
                  if (providers.isEmpty) {
                    return EmptyState(
                      type: EmptyStateType.search,
                      title: 'Nenhum resultado.',
                      subtitle:
                          'Não encontramos prestadores para "${_query.isEmpty ? 'sua busca' : _query}". Tente ampliar os filtros.',
                      buttonLabel: 'Limpar filtros',
                      onButton: () {
                        _ctrl.clear();
                        setState(() => _query = '');
                        ref.read(_searchFiltersProvider.notifier).state =
                            const SearchFilters();
                      },
                    );
                  }
                  return Column(
                    children: [
                      // Resultado count + ordenação
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: Row(
                          children: [
                            Text(
                              '${providers.length} prestadores',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: () => _showSortSheet(context),
                              child: Row(
                                children: [
                                  Text(
                                    _sortLabel(_orderBy),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const Icon(
                                    Icons.expand_more_rounded,
                                    size: 16,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: RefreshIndicator(
                          color: AppColors.primary,
                          onRefresh: () =>
                              ref.refresh(searchResultsProvider(_query).future),
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                            itemCount: providers.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, i) =>
                                _ProviderCard(provider: providers[i]),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _sortLabel(String key) => switch (key) {
    'avaliacao' => 'Melhor avaliação',
    'preco' => 'Menor preço',
    'tempo_resposta' => 'Mais rápido',
    _ => 'Relevância',
  };

  void _showSortSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ordenar por',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            ...[
              ('relevancia', 'Relevância'),
              ('avaliacao', 'Melhor avaliação'),
              ('preco', 'Menor preço'),
              ('tempo_resposta', 'Mais rápido'),
            ].map(
              (item) => ListTile(
                title: Text(item.$2),
                trailing: _orderBy == item.$1
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.primary,
                      )
                    : null,
                onTap: () {
                  setState(() => _orderBy = item.$1);
                  ref.read(_searchFiltersProvider.notifier).state = ref
                      .read(_searchFiltersProvider)
                      .copyWith(orderBy: item.$1);
                  Navigator.pop(context);
                },
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _FilterChip({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(
              Icons.close_rounded,
              size: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Provider card (lista) ──────────────────────────────────────────────────
class _ProviderCard extends StatelessWidget {
  final ProviderModel provider;

  const _ProviderCard({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => context.push('/providers/${provider.id}'),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              _ColoredAvatar(name: provider.nome, radius: 28),
              const SizedBox(width: 12),
              // Infos
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            provider.nome,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (provider.isVerificado)
                          Container(
                            margin: const EdgeInsets.only(right: 4),
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: AppColors.info,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              size: 10,
                              color: Colors.white,
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warningLight,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'TOP',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: AppColors.warning,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (provider.categorias.isNotEmpty)
                          provider.categorias.first,
                        if (provider.totalServicos > 0)
                          '· ${provider.totalServicos} trabalhos',
                      ].join(' '),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 13,
                          color: AppColors.primary,
                        ),
                        Text(
                          ' ${provider.avaliacao.toStringAsFixed(1)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          ' (${provider.totalAvaliacoes})',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textTertiary,
                          ),
                        ),
                        if (provider.distanciaKm != null) ...[
                          const Text(
                            ' · ',
                            style: TextStyle(color: AppColors.textTertiary),
                          ),
                          Text(
                            provider.distanciaLabel,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (provider.precoFrom != null)
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(fontFamily: 'Inter'),
                          children: [
                            const TextSpan(
                              text: 'A PARTIR DE ',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.textTertiary,
                                letterSpacing: 0.3,
                              ),
                            ),
                            TextSpan(
                              text:
                                  'R\$ ${provider.precoFrom!.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const TextSpan(
                              text: '/visita',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Botão solicitar
              ElevatedButton(
                onPressed: () => context.push('/providers/${provider.id}'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(82, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Solicitar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColoredAvatar extends StatelessWidget {
  final String name;
  final double radius;

  const _ColoredAvatar({required this.name, required this.radius});

  static const _colors = [
    Color(0xFF1ABC9C),
    Color(0xFF2980B9),
    Color(0xFF8E44AD),
    Color(0xFF27AE60),
    Color(0xFFE67E22),
    Color(0xFFE74C3C),
    Color(0xFF2C3E50),
    Color(0xFF16A085),
  ];

  @override
  Widget build(BuildContext context) {
    final idx = name.codeUnits.fold(0, (a, b) => a + b) % _colors.length;
    final initials = name.trim().split(' ').length >= 2
        ? '${name.trim().split(' ').first[0]}${name.trim().split(' ').last[0]}'
              .toUpperCase()
        : name.substring(0, name.length.clamp(0, 2)).toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: _colors[idx],
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.55,
        ),
      ),
    );
  }
}

// ── Bottom sheet de Filtros ─────────────────────────────────────────────────
class _FiltersSheet extends StatefulWidget {
  final SearchFilters initialFilters;
  final List<Map<String, dynamic>> categories;
  final void Function(SearchFilters) onApply;

  const _FiltersSheet({
    required this.initialFilters,
    required this.categories,
    required this.onApply,
  });

  @override
  State<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<_FiltersSheet> {
  late SearchFilters _filters;

  @override
  void initState() {
    super.initState();
    _filters = widget.initialFilters;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Row(
              children: [
                const Text(
                  'Filtros',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => setState(() => _filters = const SearchFilters()),
                  child: const Text(
                    'Limpar tudo',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Categorias
                  const Text(
                    'CATEGORIAS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: widget.categories.map((c) {
                      final selected = _filters.categorias.contains(c['nome']);
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            final updated = List<String>.from(
                              _filters.categorias,
                            );
                            if (selected) {
                              updated.remove(c['nome']);
                            } else {
                              updated.add(c['nome'] as String);
                            }
                            _filters = _filters.copyWith(categorias: updated);
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.dark
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: selected
                                  ? AppColors.dark
                                  : AppColors.border,
                            ),
                          ),
                          child: Text(
                            c['nome'] ?? '',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  // Faixa de preço
                  Row(
                    children: [
                      const Text(
                        'FAIXA DE PREÇO',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'R\$ ${_filters.precoMin.toStringAsFixed(0)} — R\$ ${_filters.precoMax.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  RangeSlider(
                    values: RangeValues(_filters.precoMin, _filters.precoMax),
                    min: 0,
                    max: 1000,
                    divisions: 20,
                    activeColor: AppColors.primary,
                    inactiveColor: AppColors.border,
                    onChanged: (v) => setState(
                      () => _filters = _filters.copyWith(
                        precoMin: v.start,
                        precoMax: v.end,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Avaliação mínima
                  const Text(
                    'AVALIAÇÃO MÍNIMA',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _RatingOption(
                        label: 'Todos',
                        value: 0,
                        selected: _filters.minAvaliacao == 0,
                        onTap: () => setState(
                          () => _filters = _filters.copyWith(minAvaliacao: 0),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _RatingOption(
                        label: '★ 3+',
                        value: 3,
                        selected: _filters.minAvaliacao == 3,
                        onTap: () => setState(
                          () => _filters = _filters.copyWith(minAvaliacao: 3),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _RatingOption(
                        label: '★ 4+',
                        value: 4,
                        selected: _filters.minAvaliacao == 4,
                        onTap: () => setState(
                          () => _filters = _filters.copyWith(minAvaliacao: 4),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _RatingOption(
                        label: '★ 4.5+',
                        value: 4.5,
                        selected: _filters.minAvaliacao == 4.5,
                        onTap: () => setState(
                          () => _filters = _filters.copyWith(minAvaliacao: 4.5),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _RatingOption(
                        label: '★ 5',
                        value: 5,
                        selected: _filters.minAvaliacao == 5,
                        onTap: () => setState(
                          () => _filters = _filters.copyWith(minAvaliacao: 5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Outros
                  const Text(
                    'OUTROS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _ToggleRow(
                    title: 'Apenas verificados (KYC)',
                    subtitle: 'Documento e identidade conferidos',
                    value: _filters.apenasVerificados,
                    onChanged: (v) => setState(
                      () => _filters = _filters.copyWith(apenasVerificados: v),
                    ),
                  ),
                  _ToggleRow(
                    title: 'Disponível hoje',
                    subtitle: 'Slot livre nas próximas 6h',
                    value: _filters.disponivelHoje,
                    onChanged: (v) => setState(
                      () => _filters = _filters.copyWith(disponivelHoje: v),
                    ),
                  ),
                  _ToggleRow(
                    title: 'Aceita PIX',
                    subtitle: 'Pagamento instantâneo',
                    value: _filters.aceitaPix,
                    onChanged: (v) => setState(
                      () => _filters = _filters.copyWith(aceitaPix: v),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),

          // Botão aplicar
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              MediaQuery.of(context).padding.bottom + 16,
            ),
            child: ElevatedButton(
              onPressed: () => widget.onApply(_filters),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                _filters.activeCount > 0
                    ? 'Mostrar resultados'
                    : 'Ver prestadores',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RatingOption extends StatelessWidget {
  final String label;
  final double value;
  final bool selected;
  final VoidCallback onTap;

  const _RatingOption({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.dark : AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColors.dark : AppColors.border,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final void Function(bool) onChanged;

  const _ToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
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
            activeThumbColor: AppColors.primary,
            activeTrackColor: AppColors.dark,
          ),
        ],
      ),
    );
  }
}
