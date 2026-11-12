import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/speech/voice_dictation.dart';
import '../../../core/widgets/home_notice.dart';
import '../../../core/widgets/kyc_banner.dart';
import '../../../core/widgets/voice_input_button.dart';
import '../../auth/providers/auth_provider.dart';
import '../../notifications/widgets/notification_bell_icon.dart';
import '../../discovery/widgets/ai_search_processing_view.dart';
import '../../discovery/widgets/provider_horizontal_card.dart';
import '../../discovery/widgets/ai_response_text.dart';
import '../../discovery/models/provider_model.dart';
import '../../discovery/providers/categorias_catalogo_provider.dart';
import '../../discovery/services/search_ia_service.dart';
import '../../discovery/services/search_ia_session.dart';
import '../../profile/local_cadastro.dart';
import '../../profile/screens/addresses_screen.dart';
import '../providers/home_provider.dart';
import '../services/platform_settings_service.dart';
import '../widgets/inicio_widgets.dart';
import '../widgets/mais_categorias_sheet.dart';
import '../../../core/utils/categoria_icone.dart';
import '../../../core/widgets/workin_icon.dart';

final _homeSettingsProvider = FutureProvider.autoDispose<PlatformSettings>(
  (ref) => PlatformSettingsService().load(),
);

typedef AiProviderSearch =
    Future<SearchIAResult> Function({
      required String message,
      required String sessionId,
      String? estado,
      String? cidade,
    });

class ClientHomeScreen extends ConsumerStatefulWidget {
  final AiProviderSearch? aiProviderSearch;
  final VoiceDictation? voiceDictation;

  const ClientHomeScreen({
    super.key,
    this.aiProviderSearch,
    this.voiceDictation,
  });
  @override
  ConsumerState<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _AiHomeState {
  final bool loading;
  final String? response;
  final String? error;
  final List<ProviderModel> providers;
  final String query;

  const _AiHomeState({
    this.loading = false,
    this.response,
    this.error,
    this.providers = const [],
    this.query = '',
  });

  bool get visible =>
      !loading && (response != null || error != null || providers.isNotEmpty);
}

class _ClientHomeScreenState extends ConsumerState<ClientHomeScreen> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  final _searchFocused = ValueNotifier(false);
  final _dictating = ValueNotifier(false);
  final _aiState = ValueNotifier(const _AiHomeState());
  final _searchIA = const SearchIAService();
  late final Listenable _searchChrome = Listenable.merge([
    _searchFocused,
    _dictating,
  ]);
  int _aiSearchId = 0;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(_onSearchFocusChange);
  }

  void _onSearchFocusChange() {
    if (!mounted) return;
    _searchFocused.value = _searchFocus.hasFocus;
  }

  @override
  void dispose() {
    _searchFocus.removeListener(_onSearchFocusChange);
    _searchFocus.dispose();
    _searchController.dispose();
    _searchFocused.dispose();
    _dictating.dispose();
    _aiState.dispose();
    super.dispose();
  }

  void _search({bool ai = false, bool filters = false}) {
    final query = _searchController.text.trim();
    FocusScope.of(context).unfocus();
    if (ai) {
      _searchWithAi(query);
      return;
    }
    context.push(
      Uri(
        path: '/search',
        queryParameters: {
          if (query.isNotEmpty) 'q': query,
          if (filters) 'filters': '1',
        },
      ).toString(),
    );
  }

  Future<void> _searchWithAi(String query) async {
    if (query.isEmpty) return;
    final searchId = ++_aiSearchId;
    _aiState.value = _AiHomeState(loading: true, query: query);

    try {
      final local = await ref.read(localCadastroProvider.future);
      if (!mounted || searchId != _aiSearchId) return;
      if (local == null) {
        _aiState.value = _AiHomeState(
          query: query,
          error: 'Cadastre seu endereço para buscar prestadores do seu estado.',
        );
        return;
      }
      final result =
          await (widget.aiProviderSearch ?? _searchIA.searchProviders)(
            message: query,
            sessionId: buildSearchIASessionId(
              ref.read(authProvider).user?.id,
              scope: 'home',
            ),
            estado: local.estado,
          );
      if (!mounted || searchId != _aiSearchId) return;
      final response = result.response.trim();
      _aiState.value = _AiHomeState(
        query: query,
        response: response.isEmpty ? null : response,
        providers: result.providers,
      );
    } catch (_) {
      if (!mounted || searchId != _aiSearchId) return;
      _aiState.value = _AiHomeState(
        query: query,
        error: 'Não foi possível consultar a IA agora. Tente novamente.',
      );
    }
  }

  void _closeAiSearch() {
    _aiSearchId++;
    _aiState.value = const _AiHomeState();
  }

  @override
  Widget build(BuildContext context) {
    final providers = ref.watch(homeProvidersProvider);
    final local = ref.watch(localCadastroProvider);
    final orders = ref.watch(homeOrdersProvider);
    final proposals = ref.watch(homeProposalsProvider);
    final user = ref.watch(authProvider.select((state) => state.user));
    final name = (user?.nome ?? '').trim();
    final addresses =
        ref.watch(addressesProvider).asData?.value ?? const <AddressModel>[];
    AddressModel? address;
    for (final candidate in addresses) {
      if (candidate.isPrincipal) {
        address = candidate;
        break;
      }
    }
    if (address == null && addresses.isNotEmpty) address = addresses.first;
    final location = [
      address?.bairro,
      address?.cidade,
    ].whereType<String>().where((part) => part.trim().isNotEmpty).join(' · ');
    final settings =
        ref.watch(_homeSettingsProvider).asData?.value ??
        const PlatformSettings();
    final categories = [...PlatformSettingsService.defaultCategories];
    final preferred = settings.firstCategory;
    if (preferred != null && preferred.isNotEmpty) {
      categories.removeWhere(
        (name) => name.toLowerCase() == preferred.toLowerCase(),
      );
      categories.insert(0, preferred);
    }
    final topPadding = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(homeOrdersProvider);
          ref.invalidate(homeProposalsProvider);
          ref.invalidate(homeProvidersProvider);
          ref.invalidate(categoriasCatalogoProvider);
          try {
            await ref.read(homeProvidersProvider.future);
          } catch (_) {
            /* The section displays its own retry state. */
          }
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, topPadding + 16, 12, 0),
                child: TopoInicio(
                  nome: name,
                  fotoUrl: user?.fotoPerfil,
                  linha1: name.isEmpty
                      ? saudacaoDoHorario(DateTime.now())
                      : '${saudacaoDoHorario(DateTime.now())}, ${name.split(' ').first}',
                  linha2: location.isEmpty ? 'Definir endereço' : location,
                  onPerfil: () => context.push('/profile'),
                  onLinha2: () => context.push('/profile/addresses'),
                  onNotificacoes: () => context.push('/notifications'),
                  sino: const NotificationBellIcon(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const TituloSecao('Qual serviço você precisa?'),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _SearchField(
                            chrome: _searchChrome,
                            focused: _searchFocused,
                            dictating: _dictating,
                            controller: _searchController,
                            focusNode: _searchFocus,
                            onSearch: () => _search(ai: true),
                            voiceDictation: widget.voiceDictation,
                            onListeningChanged: (listening) {
                              if (!mounted) return;
                              _dictating.value = listening;
                            },
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: 'Filtrar prestadores',
                          onPressed: () => _search(filters: true),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surfaceVariant,
                            foregroundColor: AppColors.primary,
                            fixedSize: const Size(48, 48),
                          ),
                          icon: const WorkinIcon(WorkinIcons.filtros, size: 22),
                        ),
                      ],
                    ),
                    ValueListenableBuilder<_AiHomeState>(
                      valueListenable: _aiState,
                      builder: (context, ai, _) {
                        if (ai.loading) {
                          return AiSearchProcessingView(
                            key: const ValueKey('ai-search-processing'),
                            onCancel: _closeAiSearch,
                          );
                        }
                        return AnimatedSize(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: ai.visible
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: _AiSearchBubble(
                                    query: ai.query,
                                    response: ai.response,
                                    error: ai.error,
                                    providers: ai.providers,
                                    onClose: _closeAiSearch,
                                    onRetry: () => _searchWithAi(ai.query),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    const KycBanner(
                      textoAprovacao:
                          'Sem ela você não consegue publicar solicitações.',
                    ),
                    const _PremiumOfferCard(),
                    const SizedBox(height: 20),
                    _CategorySection(
                      categories: categories
                          .take(settings.visibleCategories)
                          .map((name) => _HomeCategory(name: name))
                          .toList(growable: false),
                    ),
                    const SizedBox(height: 16),
                    if (orders.asData?.value.isNotEmpty == true)
                      HomeNotice(
                        label:
                            orders.asData!.value.first.servicoTitulo ??
                            'Serviço em andamento',
                        icon: WorkinIcons.agendaConfirmada,
                        onTap: () => context.push(
                          '/client/orders/${Uri.encodeComponent(orders.asData!.value.first.id)}',
                        ),
                      ),
                    if (proposals.asData?.value.isNotEmpty == true)
                      HomeNotice(
                        label:
                            '${proposals.asData!.value.length} proposta(s) aguardando resposta',
                        icon: WorkinIcons.emailNovo,
                        onTap: () => context.push('/client/requests'),
                      ),
                    if (orders.hasError || proposals.hasError)
                      HomeNotice(
                        label:
                            'Não foi possível atualizar seus pedidos. Tentar novamente',
                        icon: WorkinIcons.atualizar,
                        onTap: () {
                          ref.invalidate(homeOrdersProvider);
                          ref.invalidate(homeProposalsProvider);
                        },
                      ),
                    const SizedBox(height: 8),
                    TituloSecao(
                      'Mais bem avaliados',
                      acao: 'Ver todos',
                      onAcao: () => context.push('/search'),
                    ),
                  ],
                ),
              ),
            ),
            local.when(
              loading: () => const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (_, _) => SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: HomeNotice(
                    label:
                        'Não foi possível carregar sua localização. Tentar novamente',
                    icon: WorkinIcons.atualizar,
                    onTap: () => ref.invalidate(addressesProvider),
                  ),
                ),
              ),
              data: (cadastro) {
                if (cadastro == null) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: HomeNotice(
                        label:
                            'Cadastre seu endereço para ver prestadores do seu estado',
                        icon: WorkinIcons.localizacao,
                        onTap: () => context.push('/profile/addresses'),
                      ),
                    ),
                  );
                }
                return providers.when(
                  loading: () => const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                  error: (_, _) => SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: HomeNotice(
                        label:
                            'Não foi possível carregar os prestadores. Tentar novamente',
                        icon: WorkinIcons.atualizar,
                        onTap: () => ref.invalidate(homeProvidersProvider),
                      ),
                    ),
                  ),
                  data: (items) => items.isEmpty
                      ? SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: HomeNotice(
                              label:
                                  'Nenhum prestador disponível no momento. Buscar serviços',
                              icon: WorkinIcons.buscar,
                              onTap: _search,
                            ),
                          ),
                        )
                      : SliverToBoxAdapter(
                          child: SizedBox(
                            height: ProviderHorizontalCard.alturaNaLista(
                              context,
                            ),
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              itemCount: items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (_, index) => ProviderHorizontalCard(
                                key: ValueKey(items[index].id),
                                provider: items[index],
                              ),
                            ),
                          ),
                        ),
                );
              },
            ),
            SliverToBoxAdapter(
              child: SizedBox(height: MediaQuery.paddingOf(context).bottom),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  final Listenable chrome;
  final ValueNotifier<bool> focused;
  final ValueNotifier<bool> dictating;
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSearch;
  final VoiceDictation? voiceDictation;
  final ValueChanged<bool> onListeningChanged;

  const _SearchField({
    required this.chrome,
    required this.focused,
    required this.dictating,
    required this.controller,
    required this.focusNode,
    required this.onSearch,
    required this.voiceDictation,
    required this.onListeningChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: chrome,
      builder: (context, _) {
        final active = focused.value || dictating.value;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: active ? AppColors.primary : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Buscar com IA',
                onPressed: onSearch,
                style: searchBarIconStyle(color: AppColors.primary),
                icon: const WorkinIcon(WorkinIcons.ia, size: 20),
              ),
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  textInputAction: TextInputAction.search,
                  maxLength: 300,
                  onSubmitted: (_) => onSearch(),
                  style: const TextStyle(fontSize: 15),
                  decoration: InputDecoration(
                    hintText: dictating.value
                        ? 'Pode falar...'
                        : 'Busca com IA',
                    counterText: '',
                    isDense: true,
                    filled: false,
                    fillColor: Colors.transparent,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                  ),
                ),
              ),
              VoiceInputButton(
                controller: controller,
                dictation: voiceDictation,
                onListeningChanged: onListeningChanged,
                onCompleted: (_) => onSearch(),
              ),
              IconButton(
                tooltip: 'Buscar serviço',
                onPressed: onSearch,
                style: searchBarIconStyle(),
                icon: const WorkinIcon(WorkinIcons.avancar, size: 20),
              ),
              const SizedBox(width: 4),
            ],
          ),
        );
      },
    );
  }
}

class _AiSearchBubble extends StatelessWidget {
  final String query;
  final String? response;
  final String? error;
  final List<ProviderModel> providers;
  final VoidCallback onClose;
  final VoidCallback onRetry;

  const _AiSearchBubble({
    required this.query,
    required this.response,
    required this.error,
    required this.providers,
    required this.onClose,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF9F6FB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5DDEA)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const WorkinIcon(
                  WorkinIcons.ia,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'Workin IA',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: 'Fechar resposta da IA',
                onPressed: onClose,
                visualDensity: VisualDensity.compact,
                icon: const WorkinIcon(
                  WorkinIcons.fechar,
                  size: 19,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: error != null
                ? _AiSearchError(
                    key: const ValueKey('error'),
                    error: error!,
                    onRetry: onRetry,
                  )
                : _AiSearchAnswer(
                    key: const ValueKey('answer'),
                    query: query,
                    response: response,
                    providers: providers,
                  ),
          ),
        ],
      ),
    );
  }
}

class _AiSearchError extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _AiSearchError({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(39, 2, 4, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          error,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        TextButton(onPressed: onRetry, child: const Text('Tentar novamente')),
      ],
    ),
  );
}

String? _textoDaResposta(String? response) {
  final bruto = response?.trim() ?? '';
  if (bruto.isEmpty) return null;
  return bruto;
}

class _AiSearchAnswer extends StatelessWidget {
  final String query;
  final String? response;
  final List<ProviderModel> providers;

  const _AiSearchAnswer({
    super.key,
    required this.query,
    required this.response,
    required this.providers,
  });

  @override
  Widget build(BuildContext context) {
    final texto = _textoDaResposta(response);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (providers.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(39, 2, 4, 10),
            child: AiResponseText(
              text:
                  response ??
                  'Não encontramos prestadores para “$query”. Tente descrever o serviço de outra forma.',
            ),
          )
        else ...[
          if (texto != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(39, 2, 4, 0),
              child: AiResponseText(text: texto),
            ),
          const SizedBox(height: 12),
          _AiProviderSuggestions(providers: providers),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _AiProviderSuggestions extends StatelessWidget {
  final List<ProviderModel> providers;

  const _AiProviderSuggestions({required this.providers});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const ValueKey('ai-provider-results'),
      width: double.infinity,
      height: ProviderHorizontalCard.alturaNaLista(
        context,
        paddingInferior: 0,
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        primary: false,
        padding: EdgeInsets.zero,
        itemCount: providers.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final provider = providers[index];
          return ProviderHorizontalCard(
            key: ValueKey(provider.id),
            provider: provider,
          );
        },
      ),
    );
  }
}

class _HomeCategory {
  final String name;

  const _HomeCategory({required this.name});
}

class _CategorySection extends StatelessWidget {
  final List<_HomeCategory> categories;

  const _CategorySection({required this.categories});

  /// Uma linha de 5: as categorias visíveis (configuração da plataforma,
  /// no máximo 4) + "Mais".
  static const _colunas = 5;

  @override
  Widget build(BuildContext context) {
    final visiveis = categories.take(_colunas - 1).toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TituloSecao('Categorias'),
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (context, constraints) {
            const espaco = 8.0;
            final largura =
                (constraints.maxWidth - espaco * (_colunas - 1)) / _colunas;
            return Wrap(
              key: const Key('grade-categorias'),
              spacing: espaco,
              runSpacing: 14,
              children: [
                for (final category in visiveis)
                  _CategoryTile(
                    width: largura,
                    label: category.name,
                    icon: iconeDaCategoria(category.name),
                    semanticLabel: 'Buscar ${category.name}',
                    onTap: () => context.push(
                      '/search?categoria=${Uri.encodeQueryComponent(category.name)}',
                    ),
                  ),
                _CategoryTile(
                  width: largura,
                  label: 'Mais',
                  icon: WorkinIcons.categoria,
                  semanticLabel: 'Mais categorias',
                  onTap: () => abrirMaisCategorias(
                    context: context,
                    categoriasVisiveis: [
                      for (final category in visiveis) category.name,
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final double width;
  final String label;
  final WorkinIcons icon;
  final String semanticLabel;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.width,
    required this.label,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: SizedBox(
          width: width,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    Ink(
                      width: width < 60 ? width : 60,
                      height: width < 60 ? width : 60,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Center(
                        child: WorkinIcon(
                          icon,
                          color: AppColors.textPrimary,
                          maskColor: AppColors.surfaceVariant,
                          size: 30,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        height: 1.25,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PremiumOfferCard extends StatelessWidget {
  const _PremiumOfferCard();

  void _abrirPremium(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const WorkinIcon(
                WorkinIcons.premio,
                size: 36,
                color: Color(0xFF593669),
              ),
              const SizedBox(height: 16),
              const Text(
                'Workin Premium',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              const Text(
                'Sua assinatura está chegando.',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              const Text(
                'Estamos preparando os planos e as condições da oferta de lançamento. Você poderá consultar os benefícios, o valor e as regras antes de assinar.',
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'A assinatura ainda não está disponível para contratação.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Entendi'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FaixaDestaque(
      icone: WorkinIcons.premio,
      texto: 'Workin Premium · oferta especial em breve',
      onTap: () => _abrirPremium(context),
    );
  }
}
