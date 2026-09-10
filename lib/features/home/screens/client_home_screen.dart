import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../auth/providers/auth_provider.dart';
import '../../discovery/widgets/provider_horizontal_card.dart';
import '../../profile/screens/addresses_screen.dart';
import '../providers/home_provider.dart';
import '../services/platform_settings_service.dart';

final _homeSettingsProvider = FutureProvider.autoDispose<PlatformSettings>(
  (ref) => PlatformSettingsService().load(),
);

class ClientHomeScreen extends ConsumerStatefulWidget {
  const ClientHomeScreen({super.key});
  @override
  ConsumerState<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends ConsumerState<ClientHomeScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search({bool ai = false, bool filters = false}) {
    final query = _searchController.text.trim();
    FocusScope.of(context).unfocus();
    context.push(
      Uri(
        path: '/search',
        queryParameters: {
          if (query.isNotEmpty) 'q': query,
          if (ai) 'ia': '1',
          if (filters) 'filters': '1',
        },
      ).toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final providers = ref.watch(homeProvidersProvider);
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
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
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
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name.isEmpty
                                      ? 'Olá!'
                                      : 'Olá, ${name.split(' ').first}!',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: () =>
                                      context.push('/profile/addresses'),
                                  icon: const Icon(
                                    Icons.location_on_outlined,
                                    size: 18,
                                  ),
                                  label: Text(
                                    location.isEmpty
                                        ? 'Definir endereço'
                                        : location,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Meu perfil',
                            onPressed: () => context.push('/profile'),
                            icon: AppAvatar(
                              name: name.isEmpty ? 'Perfil' : name,
                              imageUrl: user?.fotoPerfil,
                              radius: 22,
                            ),
                          ),
                        ],
                      ),
                      const Text(
                        'Qual serviço você precisa?',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              textInputAction: TextInputAction.search,
                              maxLength: 300,
                              onSubmitted: (_) => _search(ai: true),
                              decoration: InputDecoration(
                                labelText: 'Busca com IA',
                                hintText: 'Descreva o serviço que precisa',
                                counterText: '',
                                prefixIcon: IconButton(
                                  tooltip: 'Buscar com IA',
                                  onPressed: () => _search(ai: true),
                                  icon: const Icon(Icons.auto_awesome_rounded),
                                ),
                                suffixIcon: IconButton(
                                  onPressed: () => _search(ai: true),
                                  tooltip: 'Buscar serviço',
                                  icon: const Icon(Icons.arrow_forward),
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Filtrar prestadores',
                            onPressed: () => _search(filters: true),
                            icon: const Icon(Icons.tune_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _CategorySection(
                        categories: categories
                            .take(settings.visibleCategories)
                            .map((name) => _HomeCategory(name: name))
                            .toList(growable: false),
                      ),
                      const SizedBox(height: 12),
                      if (orders.asData?.value.isNotEmpty == true)
                        _HomeNotice(
                          label:
                              orders.asData!.value.first.servicoTitulo ??
                              'Serviço em andamento',
                          icon: Icons.event_available_outlined,
                          onTap: () => context.push(
                            '/client/orders/${Uri.encodeComponent(orders.asData!.value.first.id)}',
                          ),
                        ),
                      if (proposals.asData?.value.isNotEmpty == true)
                        _HomeNotice(
                          label:
                              '${proposals.asData!.value.length} proposta(s) aguardando resposta',
                          icon: Icons.mark_email_unread_outlined,
                          onTap: () => context.push('/client/requests'),
                        ),
                      if (orders.hasError || proposals.hasError)
                        _HomeNotice(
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
              providers.when(
                loading: () => const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
                error: (_, _) => SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: _HomeNotice(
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
                          child: _HomeNotice(
                            label:
                                'Nenhum prestador disponível no momento. Buscar serviços',
                            icon: Icons.search,
                            onTap: _search,
                          ),
                        ),
                      )
                    : SliverToBoxAdapter(
                        child: SizedBox(
                          height: 244,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeNotice extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _HomeNotice({
    required this.label,
    required this.icon,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      leading: Icon(icon),
      title: Text(label, style: const TextStyle(fontSize: 13)),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );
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
                      'Buscar serviço',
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
