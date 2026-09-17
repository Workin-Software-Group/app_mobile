import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../models/provider_model.dart';
import '../services/search_ia_service.dart';
import '../widgets/provider_list_card.dart';

/// Busca conversacional separada da listagem com filtros.
///
/// A IA devolve, na mesma consulta, um texto de recomendação e os prestadores
/// que melhor respondem ao pedido do cliente.
class AiSearchScreen extends StatefulWidget {
  final String? initialQuery;

  const AiSearchScreen({super.key, this.initialQuery});

  @override
  State<AiSearchScreen> createState() => _AiSearchScreenState();
}

class _AiSearchScreenState extends State<AiSearchScreen> {
  final _searchIA = const SearchIAService();
  late final TextEditingController _controller;
  late final String _sessionId;
  List<ProviderModel> _providers = const [];
  String? _answer;
  String? _error;
  bool _thinking = false;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery ?? '');
    _sessionId = 'mobile-ai-search-${DateTime.now().millisecondsSinceEpoch}';
    if (_controller.text.trim().isNotEmpty) _search();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _controller.text.trim();
    if (query.isEmpty) return;

    FocusScope.of(context).unfocus();
    final requestId = ++_requestId;
    setState(() {
      _thinking = true;
      _providers = const [];
      _answer = null;
      _error = null;
    });

    try {
      final result = await _searchIA.searchProviders(
        message: query,
        sessionId: _sessionId,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _answer = result.response.trim().isEmpty ? null : result.response;
        _providers = result.providers;
        _thinking = false;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _thinking = false;
        _error = 'Não foi possível concluir a busca com IA. Tente novamente.';
      });
    }
  }

  void _clear() {
    _requestId++;
    _controller.clear();
    setState(() {
      _thinking = false;
      _providers = const [];
      _answer = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasQuery = _controller.text.trim().isNotEmpty;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _SearchHeader(
              controller: _controller,
              autofocus: !hasQuery,
              onBack: context.pop,
              onSearch: _search,
              onClear: _clear,
              onChanged: () => setState(() {}),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 420),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, .035),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: _thinking
                    ? const _ThinkingView(key: ValueKey('thinking'))
                    : !hasQuery
                    ? _AiSearchWelcome(
                        key: const ValueKey('welcome'),
                        onSuggestion: (suggestion) {
                          _controller.text = suggestion;
                          setState(() {});
                          _search();
                        },
                      )
                    : _AiResults(
                        key: const ValueKey('results'),
                        query: _controller.text.trim(),
                        answer: _answer,
                        providers: _providers,
                        error: _error,
                        onRetry: _search,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchHeader extends StatelessWidget {
  final TextEditingController controller;
  final bool autofocus;
  final VoidCallback onBack;
  final VoidCallback onSearch;
  final VoidCallback onClear;
  final VoidCallback onChanged;

  const _SearchHeader({
    required this.controller,
    required this.autofocus,
    required this.onBack,
    required this.onSearch,
    required this.onClear,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
    child: Row(
      children: [
        IconButton(
          tooltip: 'Voltar',
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        ),
        const SizedBox(width: 2),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF8F6FA),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFE6E0E8)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .035),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              controller: controller,
              autofocus: autofocus,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => onSearch(),
              onChanged: (_) => onChanged(),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                hintText: 'Pergunte à Workin IA',
                hintStyle: const TextStyle(color: AppColors.textTertiary),
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(left: 12, right: 8),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.primary,
                    size: 19,
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 40),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (controller.text.isNotEmpty)
                      IconButton(
                        tooltip: 'Limpar busca',
                        onPressed: onClear,
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    IconButton(
                      tooltip: 'Pesquisar com IA',
                      onPressed: onSearch,
                      icon: const Icon(
                        Icons.arrow_forward_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _AiSearchWelcome extends StatelessWidget {
  final ValueChanged<String> onSuggestion;

  const _AiSearchWelcome({super.key, required this.onSuggestion});

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.primary,
              size: 34,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Como posso ajudar?',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Descreva o que você precisa e a IA encontra profissionais para você.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 26),
          _Suggestion(
            label: 'Minha torneira está vazando',
            onTap: onSuggestion,
          ),
          const SizedBox(height: 10),
          _Suggestion(
            label: 'Preciso pintar a sala esta semana',
            onTap: onSuggestion,
          ),
          const SizedBox(height: 10),
          _Suggestion(
            label: 'Instalar um ar-condicionado',
            onTap: onSuggestion,
          ),
        ],
      ),
    ),
  );
}

class _Suggestion extends StatelessWidget {
  final String label;
  final ValueChanged<String> onTap;

  const _Suggestion({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFF8F6FA),
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      onTap: () => onTap(label),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(
          children: [
            const Icon(
              Icons.north_east_rounded,
              color: AppColors.primary,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ThinkingView extends StatelessWidget {
  const _ThinkingView({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          _ThinkingOrb(),
          SizedBox(height: 24),
          Text(
            'A Workin IA está pensando',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 8),
          Text(
            'Entendendo seu pedido e selecionando os prestadores mais indicados.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, height: 1.45),
          ),
        ],
      ),
    ),
  );
}

class _ThinkingOrb extends StatefulWidget {
  const _ThinkingOrb();

  @override
  State<_ThinkingOrb> createState() => _ThinkingOrbState();
}

class _ThinkingOrbState extends State<_ThinkingOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation;

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _animation,
    builder: (_, child) {
      final scale = 1 + (_animation.value * .1);
      return Transform.scale(
        scale: scale,
        child: Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFF6B3B83), AppColors.primary],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(
                  alpha: .25 + _animation.value * .2,
                ),
                blurRadius: 24,
                spreadRadius: 5,
              ),
            ],
          ),
          child: const Icon(
            Icons.auto_awesome_rounded,
            color: Colors.white,
            size: 38,
          ),
        ),
      );
    },
  );
}

class _AiResults extends StatelessWidget {
  final String query;
  final String? answer;
  final List<ProviderModel> providers;
  final String? error;
  final VoidCallback onRetry;

  const _AiResults({
    super.key,
    required this.query,
    required this.answer,
    required this.providers,
    required this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 44,
                color: AppColors.textTertiary,
              ),
              const SizedBox(height: 14),
              Text(
                error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              AppButton(label: 'Tentar novamente', onPressed: onRetry),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      itemCount: providers.length + 2,
      separatorBuilder: (_, _) =>
          const Divider(height: 1, color: Color(0xFFF0F0EE)),
      itemBuilder: (context, index) {
        if (index == 0) return _AiAnswer(query: query, answer: answer);
        if (index == 1) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              providers.isEmpty
                  ? 'Não encontramos prestadores para este pedido'
                  : '${providers.length} prestadores recomendados',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          );
        }
        return ProviderListCard(
          provider: providers[index - 2],
          isTop: index == 2,
        );
      },
    );
  }
}

class _AiAnswer extends StatelessWidget {
  final String query;
  final String? answer;

  const _AiAnswer({required this.query, required this.answer});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFF8F6FA),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE7E0EB)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(
              Icons.auto_awesome_rounded,
              size: 18,
              color: AppColors.primary,
            ),
            SizedBox(width: 7),
            Text(
              'Resposta da Workin IA',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          answer ?? 'Busquei profissionais que podem ajudar com “$query”.',
          style: const TextStyle(
            fontSize: 14,
            height: 1.45,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    ),
  );
}
