import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/utils/formatters.dart';
import '../models/provider_model.dart';
import '../services/search_ia_service.dart';

// ── Filter state ──────────────────────────────────────────────────────────────
class _Filters {
  final String query;
  final List<String> categorias;
  final double minAvaliacao; // 0=todos, 3, 4, 4.5, 5
  final RangeValues precoRange;
  final bool apenasVerificados;
  final bool disponivelHoje;
  final bool aceitaPix;
  final String? bairro;
  final String orderBy;

  const _Filters({
    this.query = '',
    this.categorias = const [],
    this.minAvaliacao = 0,
    this.precoRange = const RangeValues(0, 1000),
    this.apenasVerificados = false,
    this.disponivelHoje = false,
    this.aceitaPix = false,
    this.bairro,
    this.orderBy = 'relevancia',
  });

  int get activeCount {
    int c = 0;
    if (categorias.isNotEmpty) c++;
    if (minAvaliacao > 0) c++;
    if (precoRange.start > 0 || precoRange.end < 1000) c++;
    if (apenasVerificados) c++;
    if (disponivelHoje) c++;
    if (aceitaPix) c++;
    if (bairro != null) c++;
    return c;
  }

  List<({String label, String key})> get activeChips {
    final chips = <({String label, String key})>[];
    if (bairro != null) chips.add((label: bairro!, key: 'bairro'));
    if (minAvaliacao > 0) {
      chips.add((
        label: '★${minAvaliacao == 4.5 ? '4.5' : minAvaliacao.toInt()}+',
        key: 'rating',
      ));
    }
    if (disponivelHoje) chips.add((label: 'Hoje', key: 'hoje'));
    if (apenasVerificados) {
      chips.add((label: 'Verificados', key: 'verificados'));
    }
    if (aceitaPix) chips.add((label: 'PIX', key: 'pix'));
    return chips;
  }

  _Filters copyWith({
    String? query,
    List<String>? categorias,
    double? minAvaliacao,
    RangeValues? precoRange,
    bool? apenasVerificados,
    bool? disponivelHoje,
    bool? aceitaPix,
    String? bairro,
    bool clearBairro = false,
    String? orderBy,
  }) => _Filters(
    query: query ?? this.query,
    categorias: categorias ?? this.categorias,
    minAvaliacao: minAvaliacao ?? this.minAvaliacao,
    precoRange: precoRange ?? this.precoRange,
    apenasVerificados: apenasVerificados ?? this.apenasVerificados,
    disponivelHoje: disponivelHoje ?? this.disponivelHoje,
    aceitaPix: aceitaPix ?? this.aceitaPix,
    bairro: clearBairro ? null : (bairro ?? this.bairro),
    orderBy: orderBy ?? this.orderBy,
  );

  _Filters clear() => const _Filters();
}

// ── Screen ────────────────────────────────────────────────────────────────────
class SearchScreen extends ConsumerStatefulWidget {
  final String? initialQuery;
  final bool openFiltersOnStart;
  const SearchScreen({
    super.key,
    this.initialQuery,
    this.openFiltersOnStart = false,
  });

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late _Filters _filters;
  late TextEditingController _searchCtrl;
  final _searchIA = const SearchIAService();
  late final String _aiSessionId;
  List<ProviderModel> _results = [];
  String? _aiResponse;
  String? _aiError;
  bool _loading = false;
  bool _aiLoading = false;
  String? _error;
  int _searchSerial = 0;

  static const _sortOptions = [
    ('relevancia', 'Relevância'),
    ('avaliacao', 'Melhor avaliação'),
    ('preco_asc', 'Menor preço'),
    ('distancia', 'Mais próximo'),
  ];

  @override
  void initState() {
    super.initState();
    _filters = _Filters(query: widget.initialQuery ?? '');
    _searchCtrl = TextEditingController(text: widget.initialQuery ?? '');
    _aiSessionId = 'mobile-search-${DateTime.now().millisecondsSinceEpoch}';
    _search();
    if (widget.openFiltersOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openFilters();
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final serial = ++_searchSerial;
    final query = _filters.query.trim();
    setState(() {
      _loading = true;
      _aiLoading = query.isNotEmpty;
      _aiError = null;
      if (query.isEmpty) _aiResponse = null;
      _error = null;
    });
    try {
      final params = <String, dynamic>{
        'limit': 20,
        if (query.isNotEmpty) 'q': query,
        if (_filters.categorias.isNotEmpty)
          'categoria': _filters.categorias.join(','),
        if (_filters.minAvaliacao > 0) 'min_avaliacao': _filters.minAvaliacao,
        if (_filters.precoRange.start > 0)
          'preco_min': _filters.precoRange.start,
        if (_filters.precoRange.end < 1000)
          'preco_max': _filters.precoRange.end,
        if (_filters.apenasVerificados) 'verificado': true,
        if (_filters.disponivelHoje) 'disponivel': true,
        if (_filters.aceitaPix) 'pix': true,
        'order_by': _filters.orderBy,
      };
      final res = await ApiClient.dio.get(
        '/providers',
        queryParameters: params,
      );
      final responseData = res.data;
      final data = responseData is Map
          ? responseData['data'] ?? responseData
          : responseData;
      final list = data is Map ? data['providers'] ?? data['data'] ?? [] : data;
      final providers = list is List
          ? list
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .map(ProviderModel.fromJson)
                .toList(growable: false)
          : const <ProviderModel>[];
      if (!mounted || serial != _searchSerial) return;
      setState(() {
        _results = providers;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || serial != _searchSerial) return;
      setState(() {
        _error = 'Nao foi possivel carregar os prestadores.';
        _loading = false;
      });
    }

    if (query.isEmpty) {
      if (!mounted || serial != _searchSerial) return;
      setState(() => _aiLoading = false);
      return;
    }

    try {
      final result = await _searchIA.search(
        message: query,
        sessionId: _aiSessionId,
      );
      if (!mounted || serial != _searchSerial) return;
      setState(() {
        _aiResponse = result.response.trim().isEmpty ? null : result.response;
        _aiLoading = false;
      });
    } catch (e) {
      if (!mounted || serial != _searchSerial) return;
      setState(() {
        _aiError = 'Nao foi possivel consultar a IA agora.';
        _aiLoading = false;
      });
    }
  }

  void _submitSearch(String value) {
    setState(() => _filters = _filters.copyWith(query: value.trim()));
    _search();
  }

  void _openFilters() async {
    final updated = await showModalBottomSheet<_Filters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _FiltersSheet(filters: _filters, resultCount: _results.length),
    );
    if (updated != null) {
      setState(() => _filters = updated);
      _search();
    }
  }

  void _removeChip(String key) {
    setState(() {
      _filters = switch (key) {
        'rating' => _filters.copyWith(minAvaliacao: 0),
        'hoje' => _filters.copyWith(disponivelHoje: false),
        'verificados' => _filters.copyWith(apenasVerificados: false),
        'pix' => _filters.copyWith(aceitaPix: false),
        'bairro' => _filters.copyWith(clearBairro: true),
        _ => _filters,
      };
    });
    _search();
  }

  String get _sortLabel {
    return _sortOptions
        .firstWhere(
          (s) => s.$1 == _filters.orderBy,
          orElse: () => _sortOptions[0],
        )
        .$2;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Search bar row ──────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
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
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: () => _submitSearch(_searchCtrl.text),
                            child: Icon(
                              Icons.search_rounded,
                              size: 18,
                              color: Colors.grey.shade400,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchCtrl,
                              autofocus: _searchCtrl.text.isEmpty,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                              decoration: InputDecoration(
                                hintText: 'O que você precisa?',
                                hintStyle: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade400,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                              ),
                              textInputAction: TextInputAction.search,
                              onSubmitted: _submitSearch,
                              onChanged: (v) => setState(
                                () => _filters = _filters.copyWith(query: v),
                              ),
                            ),
                          ),
                          if (_searchCtrl.text.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                _searchCtrl.clear();
                                setState(
                                  () => _filters = _filters.copyWith(query: ''),
                                );
                                _search();
                              },
                              child: Padding(
                                padding: const EdgeInsets.only(right: 10),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: Colors.grey.shade400,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // ── Filter chips row ────────────────────────────────────
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  // Filtros pill
                  GestureDetector(
                    onTap: _openFilters,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _filters.activeCount > 0
                            ? AppColors.primary
                            : const Color(0xFF1C1C1E),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.tune_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _filters.activeCount > 0
                                ? 'Filtros · ${_filters.activeCount}'
                                : 'Filtros',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Active filter chips
                  ..._filters.activeChips.map(
                    (chip) => Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: GestureDetector(
                        onTap: () => _removeChip(chip.key),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                chip.label,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 5),
                              const Icon(
                                Icons.close_rounded,
                                size: 13,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Divider ─────────────────────────────────────────────
            const Divider(height: 1, color: Color(0xFFF0F0EE)),

            // ── Results count + sort ────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  Text(
                    _loading ? 'Buscando...' : '${_results.length} prestadores',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _showSortSheet,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _sortLabel,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 3),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Results list ────────────────────────────────────────
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                        strokeWidth: 2,
                      ),
                    )
                  : _error != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.wifi_off_rounded,
                            size: 40,
                            color: AppColors.textTertiary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _search,
                            child: const Text('Tentar novamente'),
                          ),
                        ],
                      ),
                    )
                  : _results.isEmpty
                  ? _SearchResultsList(
                      aiResponse: _aiResponse,
                      aiLoading: _aiLoading,
                      aiError: _aiError,
                      results: _results,
                      query: _filters.query,
                      onClear: () {
                        _searchCtrl.clear();
                        setState(() => _filters = const _Filters());
                        _search();
                      },
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                      itemCount:
                          _results.length +
                          ((_aiResponse != null ||
                                  _aiLoading ||
                                  _aiError != null)
                              ? 1
                              : 0),
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1, color: Color(0xFFF5F5F5)),
                      itemBuilder: (_, i) {
                        final showAi =
                            _aiResponse != null ||
                            _aiLoading ||
                            _aiError != null;
                        if (showAi && i == 0) {
                          return _SearchIACard(
                            response: _aiResponse,
                            loading: _aiLoading,
                            error: _aiError,
                          );
                        }
                        final index = showAi ? i - 1 : i;
                        return _ProviderListCard(
                          provider: _results[index],
                          isTop: index == 0,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSortSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Text(
              'Ordenar por',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            ..._sortOptions.map(
              (opt) => ListTile(
                title: Text(
                  opt.$2,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                trailing: _filters.orderBy == opt.$1
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.primary,
                      )
                    : null,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                onTap: () {
                  setState(() => _filters = _filters.copyWith(orderBy: opt.$1));
                  Navigator.pop(context);
                  _search();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Provider list card ────────────────────────────────────────────────────────
class _ProviderListCard extends StatelessWidget {
  final ProviderModel provider;
  final bool isTop;
  const _ProviderListCard({required this.provider, this.isTop = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/providers/${provider.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar
            _ColoredAvatar(
              name: provider.nome,
              imageUrl: provider.fotoPerfil,
              radius: 28,
            ),
            const SizedBox(width: 12),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name + verified + TOP badge
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                provider.nome,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (provider.isVerificado) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.verified_rounded,
                                size: 15,
                                color: Color(0xFF3B9EFF),
                              ),
                            ],
                            if (isTop) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFF7A00),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: const Text(
                                  '★ TOP',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  // Profession + years
                  Text(
                    provider.categorias.isNotEmpty
                        ? provider.categorias.first
                        : '',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Rating + distance + works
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
                          fontSize: 12,
                          color: AppColors.textTertiary,
                        ),
                      ),
                      if (provider.distanciaKm != null) ...[
                        const Text(
                          ' · ',
                          style: TextStyle(
                            color: AppColors.textTertiary,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          provider.distanciaLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      if (provider.totalServicos > 0) ...[
                        const Text(
                          ' · ',
                          style: TextStyle(
                            color: AppColors.textTertiary,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '${provider.totalServicos} trabalhos',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Price + Solicitar button
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (provider.precoFrom != null)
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
                            RichText(
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text: AppFormatters.currency(
                                      provider.precoFrom!,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF1A1A1A),
                                    ),
                                  ),
                                  const TextSpan(
                                    text: '/visita',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textTertiary,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => context.push('/providers/${provider.id}'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: const Text(
                            'Solicitar',
                            style: TextStyle(
                              fontSize: 13,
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
            ),
          ],
        ),
      ),
    );
  }
}

// ── Colored avatar (consistent color per name) ────────────────────────────────
class _SearchResultsList extends StatelessWidget {
  final String? aiResponse;
  final bool aiLoading;
  final String? aiError;
  final List<ProviderModel> results;
  final String query;
  final VoidCallback onClear;

  const _SearchResultsList({
    required this.aiResponse,
    required this.aiLoading,
    required this.aiError,
    required this.results,
    required this.query,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final showAi = aiResponse != null || aiLoading || aiError != null;
    if (!showAi && results.isEmpty) {
      return _EmptySearch(query: query, onClear: onClear);
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      itemCount: results.length + (showAi ? 1 : 0) + (results.isEmpty ? 1 : 0),
      separatorBuilder: (context, index) =>
          const Divider(height: 1, color: Color(0xFFF5F5F5)),
      itemBuilder: (_, i) {
        if (showAi && i == 0) {
          return _SearchIACard(
            response: aiResponse,
            loading: aiLoading,
            error: aiError,
          );
        }

        final index = showAi ? i - 1 : i;
        if (index >= results.length) {
          return _EmptySearch(query: query, onClear: onClear);
        }

        return _ProviderListCard(provider: results[index], isTop: index == 0);
      },
    );
  }
}

class _SearchIACard extends StatelessWidget {
  final String? response;
  final bool loading;
  final String? error;

  const _SearchIACard({
    required this.response,
    required this.loading,
    required this.error,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBF8),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFDCECDC)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 16,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Busca inteligente',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                if (loading)
                  const Text(
                    'Entendendo o que voce precisa...',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: AppColors.textSecondary,
                    ),
                  )
                else if (error != null)
                  Text(
                    error!,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: AppColors.textSecondary,
                    ),
                  )
                else
                  Text(
                    response ?? '',
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ColoredAvatar extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final double radius;
  const _ColoredAvatar({
    required this.name,
    this.imageUrl,
    required this.radius,
  });

  static const _colors = [
    Color(0xFF8A05BE),
    Color(0xFF1ABC9C),
    Color(0xFF3498DB),
    Color(0xFFE67E22),
    Color(0xFFE91E63),
    Color(0xFF2ECC71),
  ];

  Color get _color => _colors[name.codeUnits.first % _colors.length];

  String get _initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.substring(0, name.length.clamp(0, 2)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    if (imageUrl != null) {
      return AppAvatar(name: name, imageUrl: imageUrl, radius: radius);
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: _color,
      child: Text(
        _initials,
        style: TextStyle(
          fontSize: radius * 0.55,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────
class _EmptySearch extends StatelessWidget {
  final String query;
  final VoidCallback onClear;
  const _EmptySearch({required this.query, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 34,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              query.isNotEmpty
                  ? 'Nenhum resultado para "$query"'
                  : 'Nenhum prestador encontrado',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Tente outros termos ou remova os filtros',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: onClear,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Text(
                  'Limpar busca',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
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

// ══════════════════════════════════════════════════════════════════════════════
// FILTER BOTTOM SHEET
// ══════════════════════════════════════════════════════════════════════════════
class _FiltersSheet extends StatefulWidget {
  final _Filters filters;
  final int resultCount;
  const _FiltersSheet({required this.filters, required this.resultCount});

  @override
  State<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<_FiltersSheet> {
  late _Filters _f;

  static const _cats = [
    'Elétrica',
    'Encanador',
    'Reformas',
    'Limpeza',
    'Pintura',
    'Marcenaria',
    'Jardinagem',
    'Mudanças',
  ];
  static const _ratings = <(double, String)>[
    (0, 'Todos'),
    (3, '★ 3+'),
    (4, '★ 4+'),
    (4.5, '★ 4.5+'),
    (5, '★ 5'),
  ];

  @override
  void initState() {
    super.initState();
    _f = widget.filters;
  }

  void _toggleCat(String cat) {
    final list = List<String>.from(_f.categorias);
    list.contains(cat) ? list.remove(cat) : list.add(cat);
    setState(() => _f = _f.copyWith(categorias: list));
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (ctx, scroll) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Text(
                    'Filtros',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => setState(() => _f = const _Filters()),
                    child: const Text(
                      'Limpar tudo',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),

            Expanded(
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                children: [
                  // ── CATEGORIAS ─────────────────────────────────────
                  const _FilterLabel('CATEGORIAS'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _cats.map((cat) {
                      final sel = _f.categorias.contains(cat);
                      return GestureDetector(
                        onTap: () => _toggleCat(cat),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: sel ? AppColors.primary : Colors.transparent,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: sel ? AppColors.primary : AppColors.border,
                              width: sel ? 0 : 1.5,
                            ),
                          ),
                          child: Text(
                            cat,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: sel
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                              color: sel ? Colors.white : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  // ── FAIXA DE PREÇO ──────────────────────────────────
                  Row(
                    children: [
                      const _FilterLabel('FAIXA DE PREÇO'),
                      const Spacer(),
                      Text(
                        'R\$ ${_f.precoRange.start.toInt()} — R\$ ${_f.precoRange.end.toInt()}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: AppColors.primary,
                      inactiveTrackColor: AppColors.border,
                      thumbColor: AppColors.primary,
                      overlayColor: AppColors.primary.withValues(alpha: 0.1),
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 10,
                      ),
                    ),
                    child: RangeSlider(
                      values: _f.precoRange,
                      min: 0,
                      max: 1000,
                      divisions: 50,
                      onChanged: (v) =>
                          setState(() => _f = _f.copyWith(precoRange: v)),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── AVALIAÇÃO MÍNIMA ────────────────────────────────
                  const _FilterLabel('AVALIAÇÃO MÍNIMA'),
                  const SizedBox(height: 10),
                  Row(
                    children: _ratings.map((r) {
                      final sel = _f.minAvaliacao == r.$1;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(
                            () => _f = _f.copyWith(minAvaliacao: r.$1),
                          ),
                          child: Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: sel
                                  ? const Color(0xFF1C1C1E)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: sel
                                    ? const Color(0xFF1C1C1E)
                                    : AppColors.border,
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              r.$2,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: sel
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: sel
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  // ── OUTROS ──────────────────────────────────────────
                  const _FilterLabel('OUTROS'),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        _ToggleRow(
                          title: 'Apenas verificados (KYC)',
                          subtitle: 'Documento e identidade conferidos',
                          value: _f.apenasVerificados,
                          onChanged: (v) => setState(
                            () => _f = _f.copyWith(apenasVerificados: v),
                          ),
                          isLast: false,
                        ),
                        const Divider(height: 1, indent: 16),
                        _ToggleRow(
                          title: 'Disponível hoje',
                          subtitle: 'Slot livre nas próximas 6h',
                          value: _f.disponivelHoje,
                          onChanged: (v) => setState(
                            () => _f = _f.copyWith(disponivelHoje: v),
                          ),
                          isLast: false,
                        ),
                        const Divider(height: 1, indent: 16),
                        _ToggleRow(
                          title: 'Aceita PIX',
                          subtitle: 'Pagamento instantâneo',
                          value: _f.aceitaPix,
                          onChanged: (v) =>
                              setState(() => _f = _f.copyWith(aceitaPix: v)),
                          isLast: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),

            // ── Apply button ─────────────────────────────────────────
            Container(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.of(context).padding.bottom + 12,
              ),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(_f),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Mostrar ${widget.resultCount} prestadores',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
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

class _FilterLabel extends StatelessWidget {
  final String text;
  const _FilterLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: AppColors.textTertiary,
        letterSpacing: 0.8,
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool isLast;
  const _ToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
          ),
        ],
      ),
    );
  }
}
