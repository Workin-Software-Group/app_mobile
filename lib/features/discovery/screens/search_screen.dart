import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/categoria_icone.dart';
import '../../../core/utils/texto.dart';
import '../../../core/widgets/foto_com_selos.dart';
import '../../../core/widgets/voice_input_button.dart';
import '../../../core/widgets/workin_icon.dart';
import '../../auth/providers/auth_provider.dart';
import '../../profile/local_cadastro.dart';
import '../providers/categorias_catalogo_provider.dart';
import '../widgets/estado_cidade_filtro.dart';
import '../widgets/provider_list_card.dart';
import '../widgets/ai_response_text.dart';
import '../models/provider_model.dart';
import '../services/search_ia_service.dart';
import '../services/search_ia_session.dart';

// ── Filter state ──────────────────────────────────────────────────────────────
class _Filters {
  final String query;
  final List<String> categorias;
  final double minAvaliacao; // 0=todos, 3, 4, 4.5, 5
  final RangeValues precoRange;
  final String estado;
  final String? cidade;
  final String estadoPadrao;
  final String orderBy;

  const _Filters({
    this.query = '',
    this.categorias = const [],
    this.minAvaliacao = 0,
    this.precoRange = const RangeValues(0, 1000),
    this.estado = '',
    this.cidade,
    this.estadoPadrao = '',
    this.orderBy = 'relevancia',
  });

  int get activeCount {
    int c = 0;
    if (categorias.isNotEmpty) c++;
    if (minAvaliacao > 0) c++;
    if (precoRange.start > 0 || precoRange.end < 1000) c++;
    if (cidade != null && cidade!.isNotEmpty) c++;
    if (estado.isNotEmpty && estado != estadoPadrao) c++;
    return c;
  }

  List<({String label, String key, bool removable})> get activeChips {
    final chips = <({String label, String key, bool removable})>[];
    if (estado.isNotEmpty) {
      chips.add((
        label: estado,
        key: 'estado',
        removable: estado != estadoPadrao,
      ));
    }
    if (cidade != null && cidade!.isNotEmpty) {
      chips.add((label: cidade!, key: 'cidade', removable: true));
    }
    for (final categoria in categorias) {
      chips.add((label: categoria, key: 'cat:$categoria', removable: true));
    }
    if (minAvaliacao > 0) {
      chips.add((
        label: '★${minAvaliacao == 4.5 ? '4.5' : minAvaliacao.toInt()}+',
        key: 'rating',
        removable: true,
      ));
    }
    if (precoRange.start > 0 || precoRange.end < 1000) {
      chips.add((
        label: 'R\$ ${precoRange.start.toInt()}–${precoRange.end.toInt()}',
        key: 'preco',
        removable: true,
      ));
    }
    return chips;
  }

  _Filters copyWith({
    String? query,
    List<String>? categorias,
    double? minAvaliacao,
    RangeValues? precoRange,
    String? estado,
    String? cidade,
    bool clearCidade = false,
    String? estadoPadrao,
    String? orderBy,
  }) => _Filters(
    query: query ?? this.query,
    categorias: categorias ?? this.categorias,
    minAvaliacao: minAvaliacao ?? this.minAvaliacao,
    precoRange: precoRange ?? this.precoRange,
    estado: estado ?? this.estado,
    cidade: clearCidade ? null : (cidade ?? this.cidade),
    estadoPadrao: estadoPadrao ?? this.estadoPadrao,
    orderBy: orderBy ?? this.orderBy,
  );

  _Filters limparBusca() =>
      _Filters(estado: estadoPadrao, estadoPadrao: estadoPadrao);
}

// ── Screen ────────────────────────────────────────────────────────────────────
class SearchScreen extends ConsumerStatefulWidget {
  final String? initialQuery;
  final String? initialCategory;
  final bool openAiOnStart;
  final bool openFiltersOnStart;
  const SearchScreen({
    super.key,
    this.initialQuery,
    this.initialCategory,
    this.openAiOnStart = false,
    this.openFiltersOnStart = false,
  });

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late _Filters _filters;
  late TextEditingController _searchCtrl;
  late bool _showSearch;
  final _searchIA = const SearchIAService();
  List<ProviderModel> _results = [];
  List<ProviderModel> _aiRecommendedProviders = const [];
  String? _aiResponse;
  String? _aiError;
  bool _loading = false;
  bool _aiLoading = false;
  String? _error;
  int _searchSerial = 0;
  bool _localPronto = false;
  bool _semEndereco = false;
  String? _cidadeDoCadastro;

  static const _sortOptions = [
    ('relevancia', 'Relevância'),
    ('avaliacao', 'Melhor avaliação'),
    ('preco_asc', 'Menor preço'),
    ('distancia', 'Mais próximo'),
  ];

  @override
  void initState() {
    super.initState();
    _filters = _Filters(
      query: widget.initialQuery ?? '',
      categorias: [
        if (widget.initialCategory?.isNotEmpty == true) widget.initialCategory!,
      ],
    );
    _searchCtrl = TextEditingController(text: widget.initialQuery ?? '');
    _showSearch = widget.openAiOnStart || _searchCtrl.text.isNotEmpty;
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepararLocal());
  }

  Future<void> _prepararLocal() async {
    try {
      final local = await ref.read(localCadastroProvider.future);
      if (!mounted) return;
      if (local == null) {
        setState(() {
          _localPronto = true;
          _semEndereco = true;
        });
        return;
      }
      setState(() {
        _localPronto = true;
        _cidadeDoCadastro = local.cidade;
        _filters = _filters.copyWith(
          estado: local.estado,
          estadoPadrao: local.estado,
        );
      });
      final aplicouFiltro = widget.openFiltersOnStart
          ? await _openFilters()
          : false;
      if (!mounted || aplicouFiltro) return;
      await _search();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _localPronto = true;
        _error = 'Nao foi possivel carregar sua localizacao.';
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_filters.estado.isEmpty) return;
    final serial = ++_searchSerial;
    final query = _filters.query.trim();
    setState(() {
      _loading = true;
      _aiLoading = query.isNotEmpty;
      _aiError = null;
      if (query.isEmpty) {
        _aiResponse = null;
        _aiRecommendedProviders = const [];
      }
      _error = null;
    });
    try {
      final categorias = await _categoriasParaBusca();
      if (!mounted || serial != _searchSerial) return;
      final params = <String, dynamic>{
        'limit': 20,
        if (query.isNotEmpty) 'q': query,
        if (categorias.isNotEmpty) 'categoria': categorias.join(','),
        if (_filters.minAvaliacao > 0) 'min_avaliacao': _filters.minAvaliacao,
        if (_filters.precoRange.start > 0)
          'preco_min': _filters.precoRange.start,
        if (_filters.precoRange.end < 1000)
          'preco_max': _filters.precoRange.end,
        'estado': _filters.estado,
        if (_filters.cidade != null && _filters.cidade!.isNotEmpty)
          'cidade': _filters.cidade,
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
        _results = _aplicarFiltrosLocais(providers);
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
      final result = await _searchIA.searchProviders(
        message: query,
        sessionId: buildSearchIASessionId(
          ref.read(currentUserProvider)?.id,
          scope: 'search',
        ),
        estado: _filters.estado,
        cidade: _filters.cidade,
      );
      if (!mounted || serial != _searchSerial) return;
      setState(() {
        _aiResponse = result.response.trim().isEmpty ? null : result.response;
        _aiRecommendedProviders = result.providers;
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

  Future<List<String>> _categoriasParaBusca() async {
    final nomes = _filters.categorias.where((nome) => !nome.contains(','));
    if (nomes.isEmpty) return const [];
    final sub = ref.listenManual(categoriasCatalogoProvider.future, (_, _) {});
    try {
      final catalogo = await sub.read().timeout(const Duration(seconds: 8));
      return categoriasCanonicas(nomes, catalogo);
    } catch (_) {
      return categoriasCanonicas(nomes, const []);
    } finally {
      sub.close();
    }
  }

  void _toggleSearchField() {
    if (_showSearch && _searchCtrl.text.isNotEmpty) {
      _searchCtrl.clear();
      setState(() {
        _showSearch = false;
        _filters = _filters.copyWith(query: '');
      });
      _search();
      return;
    }
    setState(() => _showSearch = !_showSearch);
  }

  void _submitSearch(String value) {
    setState(() => _filters = _filters.copyWith(query: value.trim()));
    _search();
  }

  Future<bool> _openFilters() async {
    final updated = await showModalBottomSheet<_Filters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _FiltersSheet(filters: _filters, cidadeDoCadastro: _cidadeDoCadastro),
    );
    if (updated == null) return false;
    setState(() => _filters = updated);
    await _search();
    return true;
  }

  List<ProviderModel> _aplicarFiltrosLocais(List<ProviderModel> providers) {
    final categorias = _filters.categorias
        .map(chaveDaCategoria)
        .where((c) => c.isNotEmpty)
        .toList();
    final precoMin = _filters.precoRange.start;
    final precoMax = _filters.precoRange.end;
    final filtraPreco = precoMin > 0 || precoMax < 1000;

    final filtrados = providers.where((provider) {
      if (categorias.isNotEmpty && provider.categorias.isNotEmpty) {
        final doPrestador = provider.categorias.map(chaveDaCategoria).toList();
        final texto = chaveDaCategoria(
          '${provider.nome} ${provider.descricao ?? ''}',
        );
        final combina = categorias.any(
          (categoria) =>
              doPrestador.any(
                (item) => item.contains(categoria) || categoria.contains(item),
              ) ||
              texto.contains(categoria),
        );
        if (!combina) return false;
      }
      if (_filters.minAvaliacao > 0 &&
          provider.avaliacao < _filters.minAvaliacao) {
        return false;
      }
      if (filtraPreco) {
        final preco = provider.precoFrom;
        if (preco != null && (preco < precoMin || preco > precoMax)) {
          return false;
        }
      }
      return true;
    }).toList();

    switch (_filters.orderBy) {
      case 'avaliacao':
        filtrados.sort((a, b) => b.avaliacao.compareTo(a.avaliacao));
      case 'preco_asc':
        filtrados.sort((a, b) {
          final pa = a.precoFrom ?? double.infinity;
          final pb = b.precoFrom ?? double.infinity;
          return pa.compareTo(pb);
        });
      case 'distancia':
        filtrados.sort((a, b) {
          final da = a.distanciaKm ?? double.infinity;
          final db = b.distanciaKm ?? double.infinity;
          return da.compareTo(db);
        });
    }
    return filtrados;
  }

  void _removeChip(String key) {
    setState(() {
      if (key.startsWith('cat:')) {
        final categoria = key.substring(4);
        _filters = _filters.copyWith(
          categorias: _filters.categorias
              .where((item) => item != categoria)
              .toList(),
        );
        return;
      }
      _filters = switch (key) {
        'rating' => _filters.copyWith(minAvaliacao: 0),
        'preco' => _filters.copyWith(precoRange: const RangeValues(0, 1000)),
        'cidade' => _filters.copyWith(clearCidade: true),
        'estado' => _filters.copyWith(estado: _filters.estadoPadrao),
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
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Buscar prestadores',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: _showSearch
                        ? 'Fechar pesquisa'
                        : 'Pesquisar com IA',
                    onPressed: _toggleSearchField,
                    style: IconButton.styleFrom(
                      backgroundColor: _showSearch
                          ? AppColors.primaryLight
                          : AppColors.background,
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      minimumSize: const Size(38, 38),
                      maximumSize: const Size(38, 38),
                      padding: EdgeInsets.zero,
                    ),
                    icon: Icon(
                      _showSearch
                          ? Icons.close_rounded
                          : Icons.auto_awesome_rounded,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: !_showSearch
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: 'Buscar com IA',
                              onPressed: () => _submitSearch(_searchCtrl.text),
                              style: searchBarIconStyle(
                                color: AppColors.primary,
                              ),
                              icon: const Icon(
                                Icons.auto_awesome_rounded,
                                size: 20,
                              ),
                            ),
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
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  isDense: true,
                                  filled: false,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                ),
                                textInputAction: TextInputAction.search,
                                onSubmitted: _submitSearch,
                                onChanged: (v) => setState(
                                  () => _filters = _filters.copyWith(query: v),
                                ),
                              ),
                            ),
                            VoiceInputButton(
                              controller: _searchCtrl,
                              onText: (text) => setState(
                                () => _filters = _filters.copyWith(query: text),
                              ),
                              onCompleted: _submitSearch,
                            ),
                            if (_searchCtrl.text.isNotEmpty)
                              IconButton(
                                tooltip: 'Limpar busca',
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(
                                    () =>
                                        _filters = _filters.copyWith(query: ''),
                                  );
                                  _search();
                                },
                                style: searchBarIconStyle(
                                  color: Colors.grey.shade500,
                                ),
                                icon: const Icon(Icons.close_rounded, size: 20),
                              )
                            else
                              const SizedBox(width: 4),
                          ],
                        ),
                      ),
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
                    onTap: () => _openFilters(),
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
                        onTap: chip.removable
                            ? () => _removeChip(chip.key)
                            : null,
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
                              if (chip.removable) ...[
                                const SizedBox(width: 5),
                                const Icon(
                                  Icons.close_rounded,
                                  size: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ],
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
              child: !_localPronto
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                        strokeWidth: 2,
                      ),
                    )
                  : _semEndereco
                  ? const _SemEnderecoBusca()
                  : _loading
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
                  : _SearchResultsList(
                      aiResponse: _aiResponse,
                      aiLoading: _aiLoading,
                      aiError: _aiError,
                      results: _results,
                      aiRecommendedProviders: _aiRecommendedProviders,
                      query: _filters.query,
                      onClear: () {
                        _searchCtrl.clear();
                        setState(() => _filters = _filters.limparBusca());
                        _search();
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
class _SearchResultsList extends StatelessWidget {
  final String? aiResponse;
  final bool aiLoading;
  final String? aiError;
  final List<ProviderModel> results;
  final List<ProviderModel> aiRecommendedProviders;
  final String query;
  final VoidCallback onClear;

  const _SearchResultsList({
    required this.aiResponse,
    required this.aiLoading,
    required this.aiError,
    required this.results,
    required this.aiRecommendedProviders,
    required this.query,
    required this.onClear,
  });

  int _itemCount(
    bool showAi,
    bool showAiRecommended,
    List<ProviderModel> otherResults,
  ) {
    var count = otherResults.length;
    if (showAi) count++;
    if (showAiRecommended) count += 1 + aiRecommendedProviders.length;
    if (showAiRecommended && otherResults.isNotEmpty) count++;
    if (count == 0) count++;
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final showAiRecommended = aiRecommendedProviders.isNotEmpty;
    final showAi = aiLoading || aiError != null || aiResponse != null;
    final recommendedIds = aiRecommendedProviders
        .map((provider) => provider.id)
        .where((id) => id.isNotEmpty)
        .toSet();
    final otherResults = results
        .where((provider) => !recommendedIds.contains(provider.id))
        .toList(growable: false);
    if (!showAi && results.isEmpty && !showAiRecommended) {
      return _EmptySearch(query: query, onClear: onClear);
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      itemCount: _itemCount(showAi, showAiRecommended, otherResults),
      separatorBuilder: (context, index) =>
          const Divider(height: 1, color: Color(0xFFF5F5F5)),
      itemBuilder: (_, i) {
        var index = i;

        if (showAi) {
          if (index == 0) {
            return _SearchIACard(
              response: aiResponse,
              loading: aiLoading,
              error: aiError,
              provider: showAiRecommended ? aiRecommendedProviders.first : null,
            );
          }
          index--;
        }

        if (showAiRecommended) {
          if (index == 0) return const _AiSuggestedHeader();
          final aiIndex = index - 1;
          if (aiIndex < aiRecommendedProviders.length) {
            return ProviderListCard(
              provider: aiRecommendedProviders[aiIndex],
              isAiSuggested: true,
              compact: true,
            );
          }
          index -= 1 + aiRecommendedProviders.length;

          if (otherResults.isNotEmpty) {
            if (index == 0) return const _OtherResultsHeader();
            index--;
          }
        }

        if (index < otherResults.length) {
          return ProviderListCard(
            provider: otherResults[index],
            isTop: !showAiRecommended && index == 0,
          );
        }

        return _EmptySearch(query: query, onClear: onClear);
      },
    );
  }
}

class _AiSuggestedHeader extends StatelessWidget {
  const _AiSuggestedHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.auto_awesome_rounded,
            size: 16,
            color: AppColors.primary,
          ),
          const SizedBox(width: 6),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Prestadores recomendados',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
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

class _OtherResultsHeader extends StatelessWidget {
  const _OtherResultsHeader();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(0, 14, 0, 4),
    child: Text(
      'Outros resultados',
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      ),
    ),
  );
}

class _SearchIACard extends StatelessWidget {
  final String? response;
  final bool loading;
  final String? error;
  final ProviderModel? provider;

  const _SearchIACard({
    required this.response,
    required this.loading,
    required this.error,
    required this.provider,
  });

  @override
  Widget build(BuildContext context) {
    final canOpenProvider =
        provider != null && provider!.id.trim().isNotEmpty && !loading;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: const Color(0xFFF8FBF8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFFDCECDC)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: canOpenProvider
              ? () => context.push(
                  '/providers/${Uri.encodeComponent(provider!.id)}',
                )
              : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (provider != null)
                  FotoComSelos(
                    nome: provider!.nome,
                    fotoUrl: provider!.fotoPerfil,
                    radius: 24,
                    verificado: provider!.isVerificado,
                    premium: provider!.isPremium,
                  )
                else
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
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AiResponseText(text: response ?? ''),
                            if (canOpenProvider) ...[
                              const SizedBox(height: 10),
                              const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Ver prestador',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  SizedBox(width: 2),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 15,
                                    color: AppColors.primary,
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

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
class _SemEnderecoBusca extends StatelessWidget {
  const _SemEnderecoBusca();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 36,
              color: AppColors.primary,
            ),
            const SizedBox(height: 12),
            const Text(
              'Cadastre seu endereço',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Os prestadores aparecem só no estado do seu cadastro.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => context.push('/profile/addresses'),
              child: const Text('Cadastrar endereço'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FiltersSheet extends ConsumerStatefulWidget {
  final _Filters filters;
  final String? cidadeDoCadastro;
  const _FiltersSheet({required this.filters, this.cidadeDoCadastro});

  @override
  ConsumerState<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends ConsumerState<_FiltersSheet> {
  late final ValueNotifier<List<String>> _categorias;
  late final ValueNotifier<RangeValues> _preco;
  late final ValueNotifier<double> _nota;
  late final ValueNotifier<String> _estado;
  late final ValueNotifier<String> _cidade;
  SliderThemeData? _sliderTheme;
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
    _categorias = ValueNotifier(List<String>.from(widget.filters.categorias));
    _preco = ValueNotifier(widget.filters.precoRange);
    _nota = ValueNotifier(widget.filters.minAvaliacao);
    _estado = ValueNotifier(widget.filters.estado);
    _cidade = ValueNotifier(widget.filters.cidade ?? '');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sliderTheme = SliderTheme.of(context).copyWith(
      activeTrackColor: AppColors.primary,
      inactiveTrackColor: AppColors.border,
      thumbColor: AppColors.primary,
      overlayColor: AppColors.primary.withValues(alpha: 0.1),
      trackHeight: 3,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
    );
  }

  @override
  void dispose() {
    _categorias.dispose();
    _preco.dispose();
    _nota.dispose();
    _estado.dispose();
    _cidade.dispose();
    super.dispose();
  }

  void _toggleCat(String cat) {
    final list = List<String>.from(_categorias.value);
    final index = list.indexWhere(
      (item) => chaveDaCategoria(item) == chaveDaCategoria(cat),
    );
    if (index >= 0) {
      list.removeAt(index);
    } else {
      list.add(cat);
    }
    _categorias.value = list;
  }

  void _limpar() {
    _categorias.value = const [];
    _preco.value = const RangeValues(0, 1000);
    _nota.value = 0;
    _estado.value = widget.filters.estadoPadrao;
    _cidade.value = '';
  }

  void _aplicar() {
    final cidade = _cidade.value.trim();
    Navigator.of(context).pop(
      widget.filters.copyWith(
        categorias: _categorias.value,
        precoRange: _preco.value,
        minAvaliacao: _nota.value,
        estado: _estado.value,
        cidade: cidade.isEmpty ? null : cidade,
        clearCidade: cidade.isEmpty,
      ),
    );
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
                    onTap: _limpar,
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
                  EstadoCidadeCampos(
                    estado: _estado,
                    cidade: _cidade,
                    estadoDoCadastro: widget.filters.estadoPadrao,
                    cidadeDoCadastro: widget.cidadeDoCadastro,
                  ),
                  const SizedBox(height: 24),
                  const _FilterLabel('CATEGORIAS'),
                  const SizedBox(height: 10),
                  _FiltroCategorias(
                    selecionadas: _categorias,
                    catalogo: ref.watch(categoriasCatalogoProvider),
                    onRetry: () => ref.invalidate(categoriasCatalogoProvider),
                    onToggle: _toggleCat,
                  ),
                  const SizedBox(height: 24),

                  // ── FAIXA DE PREÇO ──────────────────────────────────
                  ValueListenableBuilder<RangeValues>(
                    valueListenable: _preco,
                    builder: (context, faixa, _) => Column(
                      children: [
                        Row(
                          children: [
                            const _FilterLabel('FAIXA DE PREÇO'),
                            const Spacer(),
                            Text(
                              'R\$ ${faixa.start.toInt()} — R\$ ${faixa.end.toInt()}',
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
                          data: _sliderTheme!,
                          child: RangeSlider(
                            values: faixa,
                            min: 0,
                            max: 1000,
                            divisions: 50,
                            onChanged: (v) => _preco.value = v,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── AVALIAÇÃO MÍNIMA ────────────────────────────────
                  const _FilterLabel('AVALIAÇÃO MÍNIMA'),
                  const SizedBox(height: 10),
                  ValueListenableBuilder<double>(
                    valueListenable: _nota,
                    builder: (context, nota, _) => Row(
                      children: [
                        for (final rating in _ratings)
                          Expanded(
                            child: _RatingChip(
                              label: rating.$2,
                              selected: nota == rating.$1,
                              onTap: () => _nota.value = rating.$1,
                            ),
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
                MediaQuery.paddingOf(context).bottom + 12,
              ),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _aplicar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Aplicar filtros',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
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

class _FiltroCategorias extends StatelessWidget {
  final ValueNotifier<List<String>> selecionadas;
  final AsyncValue<List<String>> catalogo;
  final VoidCallback onRetry;
  final ValueChanged<String> onToggle;

  const _FiltroCategorias({
    required this.selecionadas,
    required this.catalogo,
    required this.onRetry,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return catalogo.when(
      loading: () => const SizedBox(
        height: 44,
        child: Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
            strokeWidth: 2,
          ),
        ),
      ),
      error: (_, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Não foi possível carregar as categorias.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          TextButton(onPressed: onRetry, child: const Text('Tentar novamente')),
        ],
      ),
      data: (todas) {
        return ValueListenableBuilder<List<String>>(
          valueListenable: selecionadas,
          builder: (context, atuais, _) {
            final nomes = categoriasCanonicas([...todas, ...atuais], todas);
            if (nomes.isEmpty) {
              return const Text(
                'Nenhuma categoria disponível.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              );
            }
            final resumo = atuais.isEmpty
                ? 'Todas as categorias'
                : atuais.length == 1
                ? atuais.first
                : '${atuais.length} categorias';
            return Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: AppColors.surface,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                    ),
                    builder: (context) => _ListaFiltroCategorias(
                      nomes: nomes,
                      selecionadas: selecionadas,
                      onToggle: onToggle,
                    ),
                  );
                },
                child: Ink(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      WorkinIcon(
                        atuais.length == 1
                            ? iconeDaCategoria(atuais.first)
                            : WorkinIcons.categoria,
                        size: 20,
                        color: atuais.isEmpty
                            ? AppColors.textTertiary
                            : AppColors.textPrimary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          resumo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: atuais.isEmpty
                                ? FontWeight.w400
                                : FontWeight.w600,
                            color: atuais.isEmpty
                                ? AppColors.textTertiary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ListaFiltroCategorias extends StatefulWidget {
  final List<String> nomes;
  final ValueNotifier<List<String>> selecionadas;
  final ValueChanged<String> onToggle;

  const _ListaFiltroCategorias({
    required this.nomes,
    required this.selecionadas,
    required this.onToggle,
  });

  @override
  State<_ListaFiltroCategorias> createState() => _ListaFiltroCategoriasState();
}

class _ListaFiltroCategoriasState extends State<_ListaFiltroCategorias> {
  final _busca = TextEditingController();
  final _filtro = ValueNotifier('');

  @override
  void dispose() {
    _busca.dispose();
    _filtro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final altura = MediaQuery.sizeOf(context).height * 0.72;
    final inferior = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: altura,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Categorias',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: TextField(
                controller: _busca,
                onChanged: (v) => _filtro.value = v,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Buscar categoria',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.background,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ValueListenableBuilder<String>(
                valueListenable: _filtro,
                builder: (context, termo, _) {
                  final q = semAcento(termo.trim().toLowerCase());
                  final visiveis = q.isEmpty
                      ? widget.nomes
                      : [
                          for (final nome in widget.nomes)
                            if (semAcento(nome.toLowerCase()).contains(q)) nome,
                        ];
                  if (visiveis.isEmpty) {
                    return const Center(
                      child: Text(
                        'Nenhuma categoria encontrada',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    );
                  }
                  return ValueListenableBuilder<List<String>>(
                    valueListenable: widget.selecionadas,
                    builder: (context, atuais, _) {
                      final marcadas = atuais.map(chaveDaCategoria).toSet();
                      return ListView.builder(
                        padding: EdgeInsets.fromLTRB(8, 0, 8, inferior + 12),
                        itemCount: visiveis.length,
                        itemBuilder: (context, i) {
                          final nome = visiveis[i];
                          final sel = marcadas.contains(chaveDaCategoria(nome));
                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            leading: WorkinIcon(
                              iconeDaCategoria(nome),
                              size: 22,
                              color: sel
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                            title: Text(
                              nome,
                              style: TextStyle(
                                fontWeight: sel
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            trailing: sel
                                ? const Icon(
                                    Icons.check,
                                    color: AppColors.primary,
                                  )
                                : null,
                            onTap: () => widget.onToggle(nome),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RatingChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RatingChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1C1C1E) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? const Color(0xFF1C1C1E) : AppColors.border,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            color: selected ? Colors.white : AppColors.textPrimary,
          ),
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
