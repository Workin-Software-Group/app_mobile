import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/speech/voice_dictation.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/home_notice.dart';
import '../../../core/widgets/voice_input_button.dart';
import '../../auth/providers/auth_provider.dart';
import '../../discovery/widgets/provider_horizontal_card.dart';
import '../../discovery/widgets/ai_response_text.dart';
import '../../discovery/models/provider_model.dart';
import '../../discovery/services/search_ia_service.dart';
import '../../discovery/services/search_ia_session.dart';
import '../../profile/local_cadastro.dart';
import '../../profile/screens/addresses_screen.dart';
import '../providers/home_provider.dart';
import '../services/platform_settings_service.dart';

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
      loading || response != null || error != null || providers.isNotEmpty;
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
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(homeOrdersProvider);
          ref.invalidate(homeProposalsProvider);
          ref.invalidate(homeProvidersProvider);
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
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(20, topPadding + 20, 20, 26),
                decoration: const BoxDecoration(
                  color: Color(0xFF1C0B2E),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(28),
                    bottomRight: Radius.circular(28),
                  ),
                ),
                child: Row(
                  children: [
                    Tooltip(
                      message: 'Meu perfil',
                      child: GestureDetector(
                        onTap: () => context.push('/profile'),
                        child: AppAvatar(
                          name: name.isEmpty ? 'Perfil' : name,
                          imageUrl: user?.fotoPerfil,
                          radius: 26,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateTime.now().hour < 12
                                ? 'BOM DIA ✨'
                                : DateTime.now().hour < 18
                                ? 'BOA TARDE ✨'
                                : 'BOA NOITE ✨',
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            name.isEmpty
                                ? 'Olá!'
                                : 'Olá, ${name.split(' ').first}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              height: 1.1,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Tooltip(
                      message: 'Notificações',
                      child: GestureDetector(
                        onTap: () => context.push('/notifications'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.notifications_outlined,
                            size: 20,
                            color: Colors.white,
                          ),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => context.push('/profile/addresses'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 17,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                location.isEmpty
                                    ? 'Definir endereço'
                                    : location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: AppColors.textTertiary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Qual serviço você precisa?',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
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
                          style: searchBarIconStyle(),
                          icon: const Icon(Icons.tune_rounded, size: 22),
                        ),
                      ],
                    ),
                    ValueListenableBuilder<_AiHomeState>(
                      valueListenable: _aiState,
                      builder: (context, ai, _) => AnimatedSize(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        child: ai.visible
                            ? Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: _AiSearchBubble(
                                  query: ai.query,
                                  loading: ai.loading,
                                  response: ai.response,
                                  error: ai.error,
                                  providers: ai.providers,
                                  onClose: _closeAiSearch,
                                  onRetry: () => _searchWithAi(ai.query),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const _PremiumOfferCard(),
                    const SizedBox(height: 16),
                    _CategorySection(
                      categories: categories
                          .take(settings.visibleCategories)
                          .map((name) => _HomeCategory(name: name))
                          .toList(growable: false),
                    ),
                    const SizedBox(height: 12),
                    if (orders.asData?.value.isNotEmpty == true)
                      HomeNotice(
                        label:
                            orders.asData!.value.first.servicoTitulo ??
                            'Serviço em andamento',
                        icon: Icons.event_available_outlined,
                        onTap: () => context.push(
                          '/client/orders/${Uri.encodeComponent(orders.asData!.value.first.id)}',
                        ),
                      ),
                    if (proposals.asData?.value.isNotEmpty == true)
                      HomeNotice(
                        label:
                            '${proposals.asData!.value.length} proposta(s) aguardando resposta',
                        icon: Icons.mark_email_unread_outlined,
                        onTap: () => context.push('/client/requests'),
                      ),
                    if (orders.hasError || proposals.hasError)
                      HomeNotice(
                        label:
                            'Não foi possível atualizar seus pedidos. Tentar novamente',
                        icon: Icons.refresh,
                        onTap: () {
                          ref.invalidate(homeOrdersProvider);
                          ref.invalidate(homeProposalsProvider);
                        },
                      ),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Mais bem avaliados',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.push('/search'),
                          child: const Text('Ver todos'),
                        ),
                      ],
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
                    icon: Icons.refresh,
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
                        icon: Icons.location_on_outlined,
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
                    icon: Icons.refresh,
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
                          icon: Icons.search,
                          onTap: _search,
                        ),
                      ),
                    )
                  : SliverToBoxAdapter(
                      child: SizedBox(
                        height:
                            148 + MediaQuery.textScalerOf(context).scale(64),
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 12),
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
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: active ? AppColors.primary : AppColors.border,
              width: active ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Buscar com IA',
                onPressed: onSearch,
                style: searchBarIconStyle(color: AppColors.primary),
                icon: const Icon(Icons.auto_awesome_rounded, size: 20),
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
                    hintText: dictating.value ? 'Pode falar...' : 'Busca com IA',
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
                icon: const Icon(Icons.arrow_forward_rounded, size: 20),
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
  final bool loading;
  final String? response;
  final String? error;
  final List<ProviderModel> providers;
  final VoidCallback onClose;
  final VoidCallback onRetry;

  const _AiSearchBubble({
    required this.query,
    required this.loading,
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
                child: const Icon(
                  Icons.auto_awesome_rounded,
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
                icon: const Icon(
                  Icons.close_rounded,
                  size: 19,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: loading
                ? const _AiThinkingLine(key: ValueKey('thinking'))
                : error != null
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

class _AiThinkingLine extends StatefulWidget {
  const _AiThinkingLine({super.key});

  @override
  State<_AiThinkingLine> createState() => _AiThinkingLineState();
}

class _AiThinkingLineState extends State<_AiThinkingLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation;

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(39, 2, 4, 12),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'A IA está pensando e procurando os melhores prestadores...',
              style: TextStyle(
                fontSize: 13,
                height: 1.35,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          AnimatedBuilder(
            animation: _animation,
            builder: (_, _) => SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                value: _animation.value,
                strokeWidth: 2.2,
                color: AppColors.primary,
              ),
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
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(39, 2, 0, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (providers.isNotEmpty) ...[
          Material(
            color: Colors.white.withValues(alpha: .72),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: providers.first.id.isEmpty
                  ? null
                  : () => context.push(
                      '/providers/${Uri.encodeComponent(providers.first.id)}',
                    ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppAvatar(
                      name: providers.first.nome,
                      imageUrl: providers.first.fotoPerfil,
                      radius: 25,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            providers.first.nome,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 5),
                          AiResponseText(
                            text: response ?? 'Encontrei opções para “$query”.',
                          ),
                          const SizedBox(height: 8),
                          const Row(
                            children: [
                              Flexible(
                                child: Text(
                                  'Ver prestador',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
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
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (providers.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AiResponseText(
              text:
                  response ??
                  'Não encontramos prestadores para “$query”. Tente descrever o serviço de outra forma.',
            ),
          )
        else ...[
          Text(
            '${providers.length} prestadores recomendados',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const SizedBox(height: 8),
          _AiProviderSuggestions(providers: providers, query: query),
        ],
      ],
    ),
  );
}

class _AiProviderSuggestions extends StatelessWidget {
  static const _limite = 4;

  final List<ProviderModel> providers;
  final String query;

  const _AiProviderSuggestions({required this.providers, required this.query});

  @override
  Widget build(BuildContext context) {
    final sugestoes = providers.take(_limite).toList(growable: false);
    final restantes = providers.length - sugestoes.length;

    return Column(
      key: const ValueKey('ai-provider-results'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < _limite; i++)
              Expanded(
                child: i < sugestoes.length
                    ? _AiProviderSuggestion(provider: sugestoes[i])
                    : const SizedBox.shrink(),
              ),
          ],
        ),
        if (restantes > 0)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => context.push(
                Uri(
                  path: '/ai-recommendations',
                  queryParameters: {'q': query},
                ).toString(),
                extra: providers,
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 16),
              label: Text('Ver mais ($restantes)'),
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _AiProviderSuggestion extends StatelessWidget {
  final ProviderModel provider;

  const _AiProviderSuggestion({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Abrir perfil de ${provider.nome}',
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: provider.id.isEmpty
            ? null
            : () => context.push(
                '/providers/${Uri.encodeComponent(provider.id)}',
              ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Column(
            children: [
              AppAvatar(
                name: provider.nome,
                imageUrl: provider.fotoPerfil,
                radius: 28,
              ),
              const SizedBox(height: 6),
              Text(
                provider.nome,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              if (provider.categorias.isNotEmpty)
                Text(
                  provider.categorias.first,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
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
              child: const Text('Ver todas'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 82 + MediaQuery.textScalerOf(context).scale(32),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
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
    return Semantics(
      button: true,
      label: 'Buscar ${category.name}',
      excludeSemantics: true,
      child: Tooltip(
        message: category.name,
        child: SizedBox(
          width: 80,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => context.push(
                '/search?categoria=${Uri.encodeQueryComponent(category.name)}',
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    Ink(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF0EAF4),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _categoryIcon(category.name),
                        color: Color(0xFF593669),
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      category.name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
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
              const Icon(
                Icons.workspace_premium_outlined,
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
    return Material(
      color: const Color(0xFF251830),
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _abrirPremium(context),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            children: [
              Icon(
                Icons.workspace_premium_outlined,
                size: 32,
                color: Color(0xFFE3C999),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Seja Premium',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Oferta especial em breve',
                      style: TextStyle(fontSize: 11, color: Color(0xFFD3C9DA)),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_rounded,
                size: 19,
                color: Color(0xFFE3C999),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
