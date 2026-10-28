import 'dart:typed_data';

import 'package:dio/dio.dart' show FormData, MultipartFile;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/midia_url.dart';
import '../../../core/utils/navegacao.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/imagem_rede.dart';
import '../../../core/widgets/onboarding_progress.dart';
import '../../../core/widgets/star_rating.dart';
import '../../../core/utils/categoria_icone.dart';
import '../../../core/widgets/workin_icon.dart';
import '../../auth/providers/auth_provider.dart';
import '../../discovery/areas_publicas.dart';
import '../../profile/raio_atuacao_local.dart';
import '../../profile/screens/addresses_screen.dart';
import '../providers/provider_profile_provider.dart';
import '../services/provider_response_parser.dart';

typedef _ProfileMessage = void Function(String message, {bool error});

// ── Provider data ─────────────────────────────────────────────────────────────
class ProfessionalProfileScreen extends ConsumerStatefulWidget {
  final bool isOnboarding;
  const ProfessionalProfileScreen({super.key, this.isOnboarding = false});

  @override
  ConsumerState<ProfessionalProfileScreen> createState() =>
      _ProfessionalProfileScreenState();
}

class _ProfessionalProfileScreenState
    extends ConsumerState<ProfessionalProfileScreen> {
  final _sobreMimCtrl = TextEditingController();
  final _profissaoCtrl = TextEditingController();

  Set<String> _categoriaIds = {};
  bool _loading = false;
  bool _initialized = false;
  bool _initializationScheduled = false;

  static const int _maxChars = 500;

  @override
  void initState() {
    super.initState();
    _sobreMimCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _sobreMimCtrl.dispose();
    _profissaoCtrl.dispose();
    super.dispose();
  }

  void _initFromData(Map<String, dynamic> data) {
    if (_initialized) return;
    _initialized = true;
    _sobreMimCtrl.text = lerAreasPublicas(
      (data['descricao'] ?? data['bio'] ?? data['sobre_mim'] ?? '').toString(),
    ).bio;
    _profissaoCtrl.text = (data['profissao'] ?? data['categoria'] ?? '')
        .toString();
    final ids = data['categoria_ids'];
    setState(() {
      _categoriaIds = ids is List
          ? ids.map((item) => item.toString()).toSet()
          : <String>{};
    });
  }

  void _scheduleInitialization(Map<String, dynamic> data) {
    if (_initialized || _initializationScheduled) return;
    _initializationScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initFromData(data);
    });
  }

  void _toggleCategoria(String id) {
    setState(() {
      if (_categoriaIds.contains(id)) {
        _categoriaIds.remove(id);
      } else {
        _categoriaIds.add(id);
      }
    });
  }

  Future<void> _save() async {
    if (_sobreMimCtrl.text.trim().isEmpty) {
      _snack('Escreva algo sobre você', error: true);
      return;
    }
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final enderecos = await ref.read(addressesProvider.future);
      await ApiClient.dio.put(
        '/providers/me',
        data: {
          'descricao': bioComAreas(
            _sobreMimCtrl.text.trim(),
            mapasDeAreas(enderecos),
          ),
          'profissao': _profissaoCtrl.text.trim(),
          'categoria_ids': _categoriaIds.toList(),
        },
      );
      ref.invalidate(providerProfileProvider);
      _snack('Perfil salvo com sucesso!');
      if (widget.isOnboarding && mounted) {
        context.go('/provider');
      } else if (mounted) {
        context.pop();
      }
    } catch (_) {
      _snack('Nao foi possivel salvar o perfil profissional.', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  int _percentualCompleto(String? foto) {
    final itens = [
      (foto ?? '').trim().isNotEmpty,
      _profissaoCtrl.text.trim().isNotEmpty,
      _sobreMimCtrl.text.trim().isNotEmpty,
      _categoriaIds.isNotEmpty,
    ];
    return (itens.where((e) => e).length * 100 / itens.length).round();
  }

  String _dicaCompletude(String? foto) {
    if ((foto ?? '').trim().isEmpty) return 'Adicione uma foto de perfil';
    if (_profissaoCtrl.text.trim().isEmpty) return 'Informe sua profissão';
    if (_sobreMimCtrl.text.trim().isEmpty) return 'Escreva sobre você';
    if (_categoriaIds.isEmpty) return 'Selecione suas especialidades';
    return 'Seu perfil está completo';
  }

  String _iniciaisDe(String nome) {
    final partes = nome.trim().split(RegExp(r'\s+'));
    if (partes.length >= 2) {
      return '${partes.first.characters.first}${partes.last.characters.first}'
          .toUpperCase();
    }
    return nome.trim().characters.take(2).toString().toUpperCase();
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? AppColors.error : AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final profileAsync = ref.watch(providerProfileProvider);
    final providerId = (profileAsync.valueOrNull)?['id']?.toString();

    profileAsync.whenData(_scheduleInitialization);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: widget.isOnboarding
          ? null
          : AppBar(
              backgroundColor: AppColors.background,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              elevation: 0,
              titleSpacing: 0,
              leading: BackButton(
                onPressed: () => voltar(context, fallback: '/provider/profile'),
              ),
              title: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Meu perfil profissional',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    'É como clientes te enxergam',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              centerTitle: false,
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: GestureDetector(
                    onTap: providerId == null || providerId.isEmpty
                        ? null
                        : () => _openPublicProfile(context, providerId),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.border,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(
                            Icons.visibility_outlined,
                            size: 15,
                            color: AppColors.textPrimary,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Visualizar',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ── Onboarding progress ─────────────────────────────
                      if (widget.isOnboarding) ...[
                        const OnboardingProgress(step: 3, total: 3),
                        const SizedBox(height: 20),
                      ],

                      // ── Avatar + name ───────────────────────────────────
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            children: [
                              if ((user?.fotoPerfil ?? '').trim().isEmpty)
                                CircleAvatar(
                                  radius: 40,
                                  backgroundColor: const Color(0xFFE6E6E2),
                                  child: Text(
                                    _iniciaisDe(user?.nome ?? 'P'),
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.dark,
                                    ),
                                  ),
                                )
                              else
                                AppAvatar(
                                  name: user?.nome ?? 'P',
                                  imageUrl: user?.fotoPerfil,
                                  radius: 40,
                                ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: GestureDetector(
                                  onTap: () => context.push('/profile/edit'),
                                  child: Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      color: AppColors.dark,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_outlined,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        user?.nome ?? '',
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (user?.isVerificado == true)
                                      const Padding(
                                        padding: EdgeInsets.only(left: 4),
                                        child: Icon(
                                          Icons.verified_outlined,
                                          size: 18,
                                          color: AppColors.dark,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                GestureDetector(
                                  onTap: () => _showProfissaoEdit(context),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          _profissaoCtrl.text.isEmpty
                                              ? 'Adicionar profissão'
                                              : _profissaoCtrl.text,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: _profissaoCtrl.text.isEmpty
                                                ? AppColors.textTertiary
                                                : AppColors.textSecondary,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.edit_rounded,
                                        size: 13,
                                        color: AppColors.textTertiary,
                                      ),
                                    ],
                                  ),
                                ),
                                if (!widget.isOnboarding)
                                  profileAsync.whenOrNull(
                                    data: (d) {
                                      final avg = parseProviderDouble(
                                        d['avaliacao'] ?? d['media_avaliacao'],
                                      );
                                      if (avg <= 0) return null;
                                      final total =
                                          d['total_avaliacoes'] ??
                                          d['avaliacoes_count'] ??
                                          0;
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.star_rounded,
                                              size: 13,
                                              color: AppColors.warning,
                                            ),
                                            const SizedBox(width: 3),
                                            Text(
                                              '${avg.toStringAsFixed(1)} · $total avaliações',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ) ??
                                  const SizedBox(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      if (!widget.isOnboarding) ...[
                        _CompletudeCard(
                          percentual: _percentualCompleto(user?.fotoPerfil),
                          dica: _dicaCompletude(user?.fotoPerfil),
                        ),
                        const SizedBox(height: 24),
                      ],

                      // ── Sobre mim ───────────────────────────────────────
                      const _SecaoLabel('SOBRE MIM'),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: TextField(
                          controller: _sobreMimCtrl,
                          maxLines: 5,
                          maxLength: _maxChars,
                          decoration: const InputDecoration(
                            hintText:
                                'Descreva sua experiência, especialidades e diferenciais...',
                            hintStyle: TextStyle(
                              fontSize: 13,
                              color: AppColors.textTertiary,
                              height: 1.5,
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.all(14),
                            counterText: '',
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          '${_sobreMimCtrl.text.length}/$_maxChars',
                          style: TextStyle(
                            fontSize: 11,
                            color: _sobreMimCtrl.text.length > _maxChars
                                ? AppColors.error
                                : AppColors.textTertiary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── Especialidades ──────────────────────────────────
                      const _SecaoLabel('ESPECIALIDADES'),
                      const SizedBox(height: 4),
                      const Text(
                        'Selecione as categorias de serviço que você oferece',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Consumer(
                        builder: (context, ref, _) {
                          final categoriesAsync = ref.watch(
                            providerCategoriesProvider,
                          );
                          return categoriesAsync.when(
                            loading: () => const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                            error: (error, stackTrace) => const Text(
                              'Não foi possível carregar as categorias',
                              style: TextStyle(
                                color: AppColors.textTertiary,
                                fontSize: 13,
                              ),
                            ),
                            data: (categorias) {
                              if (categorias.isEmpty) {
                                return const Text(
                                  'Nenhuma categoria disponível no momento',
                                  style: TextStyle(
                                    color: AppColors.textTertiary,
                                    fontSize: 13,
                                  ),
                                );
                              }
                              return Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: categorias.map((cat) {
                                  final id = cat['id'].toString();
                                  final nome = cat['nome']?.toString() ?? '';
                                  final selected = _categoriaIds.contains(id);
                                  return _EspChip(
                                    label: nome,
                                    selected: selected,
                                    icone: iconeDaCategoria(nome),
                                    onTap: () => _toggleCategoria(id),
                                  );
                                }).toList(),
                              );
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 20),

                      const _AreasAtuacao(),
                      const SizedBox(height: 24),

                      const _ManagementHub(),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── Bottom buttons ────────────────────────────────────────────
          Container(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              MediaQuery.of(context).padding.bottom + 12,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                if (widget.isOnboarding)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => context.go('/provider'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(
                          color: AppColors.border,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Voltar',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                if (widget.isOnboarding) const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.dark,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            widget.isOnboarding
                                ? 'Salvar e avançar'
                                : 'Salvar alterações',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showProfissaoEdit(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Sua profissão',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _profissaoCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: 'Ex: Eletricista residencial · 8 anos',
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppColors.dark,
                      width: 2,
                    ),
                  ),
                ),
                onSubmitted: (_) {
                  setState(() {});
                  Navigator.of(context).pop();
                },
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {});
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.dark,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Confirmar',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPublicProfile(BuildContext context, String providerId) {
    final target = '/providers/${Uri.encodeComponent(providerId)}';
    if (GoRouterState.of(context).uri.toString() == target) return;
    context.push(target);
  }
}

class _ManagementHub extends ConsumerWidget {
  const _ManagementHub();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final services = ref.watch(professionalServicesProvider);
    final portfolio = ref.watch(professionalPortfolioProvider);
    final reviews = ref.watch(professionalReviewsProvider);
    final reviewCount = reviews.valueOrNull?['summary'] is Map
        ? (reviews.valueOrNull!['summary'] as Map)['total']
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SecaoLabel('GERENCIE SEU PERFIL'),
        const SizedBox(height: 4),
        const Text(
          'Essas informações ficam visíveis para seus clientes.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        _ManagementCard(
          icon: Icons.receipt_long_outlined,
          title: 'Tabela de preços',
          subtitle: _summaryLabel(
            services,
            empty: 'Nenhum serviço cadastrado',
            singular: 'serviço cadastrado',
            plural: 'serviços cadastrados',
          ),
          onTap: () => context.push('/provider/professional-profile/prices'),
        ),
        _ManagementCard(
          icon: Icons.camera_alt_outlined,
          title: 'Portfólio',
          subtitle: _summaryLabel(
            portfolio,
            empty: 'Nenhuma foto publicada',
            singular: 'foto publicada',
            plural: 'fotos publicadas',
          ),
          onTap: () => context.push('/provider/professional-profile/portfolio'),
        ),
        _ManagementCard(
          icon: Icons.star_outline_rounded,
          title: 'Avaliações',
          subtitle: reviews.isLoading
              ? 'Carregando...'
              : reviews.hasError
              ? 'Toque para tentar novamente'
              : '${reviewCount ?? reviews.valueOrNull?['reviews']?.length ?? 0} recebidas',
          onTap: () => context.push('/provider/professional-profile/reviews'),
        ),
      ],
    );
  }

  static String _summaryLabel(
    AsyncValue<List<Map<String, dynamic>>> value, {
    required String empty,
    required String singular,
    required String plural,
  }) {
    if (value.isLoading) return 'Carregando...';
    if (value.hasError) return 'Toque para tentar novamente';
    final count = value.valueOrNull?.length ?? 0;
    if (count == 0) return empty;
    return '$count ${count == 1 ? singular : plural}';
  }
}

class _ManagementCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ManagementCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: AppColors.textSecondary, size: 23),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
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
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProfessionalPricesScreen extends ConsumerStatefulWidget {
  const ProfessionalPricesScreen({super.key});

  @override
  ConsumerState<ProfessionalPricesScreen> createState() =>
      _ProfessionalPricesScreenState();
}

class _ProfessionalPricesScreenState
    extends ConsumerState<ProfessionalPricesScreen> {
  void _message(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _openEditor([Map<String, dynamic>? service]) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ServiceEditorSheet(service: service),
    );
    if (changed == true && mounted) {
      ref.invalidate(professionalServicesProvider);
      ref.invalidate(providerProfileProvider);
      _message(service == null ? 'Serviço adicionado!' : 'Serviço atualizado!');
    }
  }

  @override
  Widget build(BuildContext context) {
    return _ProfessionalAreaScaffold(
      title: 'Tabela de preços',
      subtitle: 'Serviços exibidos no seu perfil público',
      action: IconButton(
        tooltip: 'Adicionar serviço',
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add_rounded),
      ),
      onRefresh: () async {
        ref.invalidate(professionalServicesProvider);
        await ref.read(professionalServicesProvider.future);
      },
      child: _ProfessionalServicesSection(
        onEdit: _openEditor,
        onChanged: () {
          ref.invalidate(professionalServicesProvider);
          ref.invalidate(providerProfileProvider);
        },
        showMessage: _message,
      ),
    );
  }
}

class ProfessionalPortfolioScreen extends ConsumerStatefulWidget {
  const ProfessionalPortfolioScreen({super.key});

  @override
  ConsumerState<ProfessionalPortfolioScreen> createState() =>
      _ProfessionalPortfolioScreenState();
}

class _ProfessionalPortfolioScreenState
    extends ConsumerState<ProfessionalPortfolioScreen> {
  bool _busy = false;

  void _message(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _addPhoto() async {
    if (_busy) return;
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 86,
      );
      if (photo == null || !mounted) return;
      final Uint8List bytes = await photo.readAsBytes();
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Publicar esta foto?'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Publicar'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      setState(() => _busy = true);
      final uploadResponse = await ApiClient.dio.post(
        '/upload',
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes(
            bytes,
            filename: photo.name.isNotEmpty
                ? photo.name
                : 'portfolio_${DateTime.now().millisecondsSinceEpoch}.jpg',
          ),
        }),
      );
      final envelope = uploadResponse.data is Map
          ? uploadResponse.data as Map
          : const {};
      final data = envelope['data'] is Map ? envelope['data'] as Map : envelope;
      final url = data['url']?.toString();
      if (url == null || url.isEmpty) {
        throw const FormatException('Upload sem URL.');
      }
      await ApiClient.dio.post(
        '/portfolio',
        data: {'tipo': 'FOTO', 'url': url},
      );
      ref.invalidate(professionalPortfolioProvider);
      _message('Foto publicada no portfólio!');
    } catch (_) {
      _message('Não foi possível publicar a foto.', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _removePhoto(Map<String, dynamic> item) async {
    final id = item['id']?.toString();
    if (id == null || id.isEmpty || _busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover foto?'),
        content: const Text('Ela deixará de aparecer no seu perfil público.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ApiClient.dio.delete('/portfolio/$id');
      ref.invalidate(professionalPortfolioProvider);
      _message('Foto removida.');
    } catch (_) {
      _message('Não foi possível remover a foto.', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _ProfessionalAreaScaffold(
      title: 'Portfólio',
      subtitle: 'Galeria pública dos seus trabalhos',
      action: IconButton(
        tooltip: 'Adicionar foto',
        onPressed: _busy ? null : _addPhoto,
        icon: const Icon(Icons.add_photo_alternate_outlined),
      ),
      onRefresh: () async {
        ref.invalidate(professionalPortfolioProvider);
        await ref.read(professionalPortfolioProvider.future);
      },
      child: _PortfolioManager(
        busy: _busy,
        onAdd: _addPhoto,
        onRemove: _removePhoto,
      ),
    );
  }
}

class ProfessionalReviewsScreen extends ConsumerWidget {
  const ProfessionalReviewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _ProfessionalAreaScaffold(
      title: 'Avaliações',
      subtitle: 'Notas e comentários recebidos',
      onRefresh: () async {
        ref.invalidate(professionalReviewsProvider);
        await ref.read(professionalReviewsProvider.future);
      },
      child: const _ProfessionalReviewsSection(showAll: true),
    );
  }
}

class _ProfessionalAreaScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? action;
  final Future<void> Function() onRefresh;

  const _ProfessionalAreaScaffold({
    required this.title,
    required this.subtitle,
    required this.child,
    required this.onRefresh,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: action == null ? null : [action!],
      ),
      body: RefreshIndicator(
        onRefresh: onRefresh,
        color: AppColors.dark,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfessionalServicesSection extends ConsumerWidget {
  final ValueChanged<Map<String, dynamic>?> onEdit;
  final VoidCallback onChanged;
  final _ProfileMessage showMessage;

  const _ProfessionalServicesSection({
    required this.onEdit,
    required this.onChanged,
    required this.showMessage,
  });

  Future<void> _remove(
    BuildContext context,
    Map<String, dynamic> service,
  ) async {
    final id = service['id']?.toString();
    if (id == null || id.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir serviço?'),
        content: const Text('O serviço deixará de aparecer no perfil público.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ApiClient.dio.delete('/services/$id');
      onChanged();
      showMessage('Serviço excluído.');
    } catch (_) {
      showMessage('Não foi possível excluir o serviço.', error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(professionalServicesProvider);
    return async.when(
      loading: () => const _SectionLoading(height: 96),
      error: (_, _) => _InlineError(
        message: 'Não foi possível carregar seus serviços.',
        onRetry: () => ref.invalidate(professionalServicesProvider),
      ),
      data: (services) {
        if (services.isEmpty) {
          return _EmptyManagerCard(
            icon: Icons.receipt_long_outlined,
            message: 'Você ainda não cadastrou serviços e valores.',
            actionLabel: 'Cadastrar primeiro serviço',
            onAction: () => onEdit(null),
          );
        }
        return Column(
          children: services
              .map((service) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (service['titulo'] ??
                                      service['nome'] ??
                                      'Serviço')
                                  .toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if ((service['descricao'] ?? '')
                                .toString()
                                .isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  service['descricao'].toString(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 5),
                            Text(
                              _servicePriceLabel(service),
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Editar serviço',
                        onPressed: () => onEdit(service),
                        icon: const Icon(Icons.edit_outlined, size: 20),
                      ),
                      IconButton(
                        tooltip: 'Excluir serviço',
                        onPressed: () => _remove(context, service),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                );
              })
              .toList(growable: false),
        );
      },
    );
  }
}

class _ServiceEditorSheet extends ConsumerStatefulWidget {
  final Map<String, dynamic>? service;

  const _ServiceEditorSheet({this.service});

  @override
  ConsumerState<_ServiceEditorSheet> createState() =>
      _ServiceEditorSheetState();
}

class _ServiceEditorSheetState extends ConsumerState<_ServiceEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _minPrice;
  late final TextEditingController _maxPrice;
  String? _categoryId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.service ?? const <String, dynamic>{};
    _name = TextEditingController(
      text: (item['titulo'] ?? item['nome'] ?? '').toString(),
    );
    _description = TextEditingController(
      text: (item['descricao'] ?? '').toString(),
    );
    _minPrice = TextEditingController(
      text: _editablePrice(
        item['preco_min'] ?? item['preco_base'] ?? item['preco'],
      ),
    );
    _maxPrice = TextEditingController(text: _editablePrice(item['preco_max']));
    _categoryId = item['categoria_id']?.toString();
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _minPrice.dispose();
    _maxPrice.dispose();
    super.dispose();
  }

  double? _parsePrice(String text) {
    final normalized = text
        .replaceAll(RegExp(r'[^0-9,.]'), '')
        .replaceAll('.', '')
        .replaceAll(',', '.');
    return double.tryParse(normalized);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false) || _saving) return;
    final minPrice = _parsePrice(_minPrice.text)!;
    final maxPrice = _maxPrice.text.trim().isEmpty
        ? null
        : _parsePrice(_maxPrice.text);
    if (maxPrice != null && maxPrice < minPrice) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('O valor máximo deve ser maior que o mínimo.'),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final data = {
        'titulo': _name.text.trim(),
        'descricao': _description.text.trim(),
        'preco_base': minPrice,
        'preco_min': minPrice,
        'preco_max': maxPrice,
        'categoria_id': _categoryId,
      };
      final id = widget.service?['id']?.toString();
      if (id == null || id.isEmpty) {
        await ApiClient.dio.post('/services', data: data);
      } else {
        await ApiClient.dio.put('/services/$id', data: data);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível salvar o serviço. Tente novamente.',
            ),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(providerCategoriesProvider);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 720),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SafeArea(
          top: false,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    widget.service == null
                        ? 'Adicionar serviço'
                        : 'Editar serviço',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Informe um valor fixo ou complete o valor máximo para criar uma faixa.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Nome do serviço',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Informe o nome do serviço'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _description,
                    maxLength: 120,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Descrição curta',
                      hintText: 'Ex.: instalação e materiais básicos',
                    ),
                  ),
                  const SizedBox(height: 4),
                  categoriesAsync.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, _) => const Text(
                      'Não foi possível carregar as categorias.',
                      style: TextStyle(color: AppColors.error),
                    ),
                    data: (categories) {
                      if (_categoryId == null && categories.isNotEmpty) {
                        _categoryId = categories.first['id']?.toString();
                      }
                      final ids = categories
                          .map((category) => category['id']?.toString())
                          .whereType<String>()
                          .toSet();
                      if (!ids.contains(_categoryId)) _categoryId = null;
                      return DropdownButtonFormField<String>(
                        initialValue: _categoryId,
                        decoration: const InputDecoration(
                          labelText: 'Categoria',
                        ),
                        items: categories
                            .map(
                              (category) => DropdownMenuItem<String>(
                                value: category['id']?.toString(),
                                child: Text(
                                  (category['nome'] ?? 'Categoria').toString(),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (value) => _categoryId = value,
                        validator: (value) =>
                            value == null ? 'Selecione uma categoria' : null,
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _minPrice,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Valor (R\$)',
                          ),
                          validator: (value) => _parsePrice(value ?? '') == null
                              ? 'Informe um valor válido'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _maxPrice,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Até (opcional)',
                          ),
                          validator: (value) =>
                              value != null &&
                                  value.trim().isNotEmpty &&
                                  _parsePrice(value) == null
                              ? 'Valor inválido'
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Salvar serviço'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PortfolioManager extends ConsumerWidget {
  final bool busy;
  final VoidCallback onAdd;
  final ValueChanged<Map<String, dynamic>> onRemove;

  const _PortfolioManager({
    required this.busy,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(professionalPortfolioProvider);
    if (busy) return const _SectionLoading(height: 132);
    return async.when(
      loading: () => const _SectionLoading(height: 132),
      error: (_, _) => _InlineError(
        message: 'Não foi possível carregar seu portfólio.',
        onRetry: () => ref.invalidate(professionalPortfolioProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return _EmptyManagerCard(
            icon: Icons.add_photo_alternate_outlined,
            message: 'Adicione fotos para clientes conhecerem seu trabalho.',
            actionLabel: 'Escolher foto',
            onAction: onAdd,
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 600 ? 4 : 3;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final url = urlMidiaPortfolio(item);
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Material(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(14),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: url == null || url.isEmpty
                            ? null
                            : () => showDialog<void>(
                                context: context,
                                builder: (_) => Dialog(
                                  child: InteractiveViewer(
                                    child: ImagemRede(
                                      url: url,
                                      expandir: false,
                                    ),
                                  ),
                                ),
                              ),
                        child: url == null || url.isEmpty
                            ? const Icon(Icons.image_outlined)
                            : ImagemRede(url: url),
                      ),
                    ),
                    Positioned(
                      top: 5,
                      right: 5,
                      child: Material(
                        color: Colors.black.withValues(alpha: .65),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => onRemove(item),
                          child: const Padding(
                            padding: EdgeInsets.all(6),
                            child: Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                              size: 17,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

class _ProfessionalReviewsSection extends ConsumerWidget {
  final bool showAll;

  const _ProfessionalReviewsSection({this.showAll = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(professionalReviewsProvider);
    return async.when(
      loading: () => const _SectionLoading(height: 120),
      error: (_, _) => _InlineError(
        message: 'Não foi possível carregar suas avaliações.',
        onRetry: () => ref.invalidate(professionalReviewsProvider),
      ),
      data: (data) {
        final reviews = data['reviews'] is List
            ? data['reviews'] as List
            : const [];
        final summary = data['summary'] is Map
            ? data['summary'] as Map
            : const {};
        final average = parseProviderDouble(
          summary['media'] ?? summary['average'],
        );
        final total = summary['total'] ?? reviews.length;
        if (reviews.isEmpty) {
          return const _EmptyManagerCard(
            icon: Icons.star_outline_rounded,
            message: 'Suas avaliações aparecerão aqui após os serviços.',
          );
        }
        return Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Text(
                    average.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StarRating(rating: average, size: 17),
                      const SizedBox(height: 3),
                      Text(
                        '$total avaliações',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ...(showAll ? reviews : reviews.take(5)).map((raw) {
              final review = raw is Map ? raw : const {};
              final evaluator = review['avaliador'] is Map
                  ? review['avaliador'] as Map
                  : const {};
              final rating = parseProviderDouble(review['nota']);
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            (evaluator['nome'] ?? 'Cliente').toString(),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        StarRating(rating: rating, size: 14),
                      ],
                    ),
                    if ((review['comentario'] ?? '')
                        .toString()
                        .trim()
                        .isNotEmpty) ...[
                      const SizedBox(height: 7),
                      Text(
                        review['comentario'].toString(),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class _EmptyManagerCard extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyManagerCard({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.textSecondary, size: 28),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          if (actionLabel != null) ...[
            const SizedBox(height: 8),
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

class _SectionLoading extends StatelessWidget {
  final double height;
  const _SectionLoading({required this.height});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
  );
}

class _InlineError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _InlineError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.errorLight,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        const Icon(Icons.error_outline_rounded, color: AppColors.error),
        const SizedBox(width: 10),
        Expanded(child: Text(message, style: const TextStyle(fontSize: 12))),
        TextButton(onPressed: onRetry, child: const Text('Tentar novamente')),
      ],
    ),
  );
}

String _editablePrice(Object? value) {
  final number = parseProviderDouble(value);
  if (number <= 0) return '';
  return number == number.roundToDouble()
      ? number.toInt().toString()
      : number.toStringAsFixed(2).replaceAll('.', ',');
}

String _servicePriceLabel(Map<String, dynamic> service) {
  final min = parseProviderDouble(
    service['preco_min'] ?? service['preco_base'] ?? service['preco'],
  );
  final max = parseProviderDouble(service['preco_max']);
  if (max > min && min > 0) {
    return '${AppFormatters.currency(min)} – ${AppFormatters.currency(max)}';
  }
  return AppFormatters.currency(min);
}

List<Map<String, dynamic>> mapasDeAreas(List<AddressModel> enderecos) {
  final ordenados = List<AddressModel>.of(enderecos)..sort((a, b) {
    if (a.isPrincipal != b.isPrincipal) return a.isPrincipal ? -1 : 1;
    return a.apelido.toLowerCase().compareTo(b.apelido.toLowerCase());
  });
  return [
    for (final endereco in ordenados)
      {
        'apelido': endereco.apelido,
        'bairro': endereco.bairro,
        'cidade': endereco.cidade,
        'estado': endereco.estado,
        'raio_atuacao_km': endereco.raioAtuacaoKm,
        'is_principal': endereco.isPrincipal,
      },
  ];
}

// ── Áreas de atuação ──────────────────────────────────────────────────────────
class _AreasAtuacao extends ConsumerStatefulWidget {
  const _AreasAtuacao();

  @override
  ConsumerState<_AreasAtuacao> createState() => _AreasAtuacaoState();
}

class _AreasAtuacaoState extends ConsumerState<_AreasAtuacao> {
  String? _ocupadoId;
  String? _areasPublicadas;

  Future<void> _publicarAreas(List<AddressModel> enderecos) async {
    try {
      final perfil = await ref.read(providerProfileProvider.future);
      final atual = perfil['descricao']?.toString() ?? '';
      final proxima = bioComAreas(atual, mapasDeAreas(enderecos));
      if (proxima == atual.trim()) return;
      await ApiClient.dio.put('/providers/me', data: {'descricao': proxima});
      ref.invalidate(providerProfileProvider);
    } catch (_) {}
  }

  List<AddressModel> _ordenadas(List<AddressModel> enderecos) {
    final copia = List<AddressModel>.of(enderecos);
    copia.sort((a, b) {
      if (a.isPrincipal != b.isPrincipal) return a.isPrincipal ? -1 : 1;
      return a.apelido.toLowerCase().compareTo(b.apelido.toLowerCase());
    });
    return copia;
  }

  Future<void> _salvar(String id, Map<String, dynamic> dados) async {
    setState(() => _ocupadoId = id);
    try {
      final resposta = await ApiClient.dio.put(
        '/addresses/${Uri.encodeComponent(id)}',
        data: dados,
      );
      final raio = dados['raio_atuacao_km'];
      if (raio is int) {
        await lembrarRaioDaResposta(resposta.data, raio, enderecoId: id);
      }
      ref.invalidate(addressesProvider);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível atualizar a área de atuação.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _ocupadoId = null);
    }
  }

  Future<void> _remover(AddressModel endereco) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Remover "${endereco.apelido}"?',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        content: const Text('Esta área de atuação deixa de aparecer no perfil.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _ocupadoId = endereco.id);
    try {
      await ApiClient.dio.delete(
        '/addresses/${Uri.encodeComponent(endereco.id)}',
      );
      await RaiosAtuacaoLocal.remover(endereco.id);
      ref.invalidate(addressesProvider);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível remover a área de atuação.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _ocupadoId = null);
    }
  }

  void _abrirFormulario(List<AddressModel> enderecos, {AddressModel? atual}) {
    mostrarFormularioEndereco(
      context,
      ref,
      address: atual,
      mostrarRaio: true,
      principalInicial: enderecos.isEmpty,
    );
  }

  @override
  Widget build(BuildContext context) {
    final areas = ref.watch(addressesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SecaoLabel('ÁREA DE ATUAÇÃO'),
        const SizedBox(height: 4),
        const Text(
          'A principal é a região base. Você pode cadastrar outras cidades e escolher o raio de cada uma.',
          style: TextStyle(
            fontSize: 12,
            height: 1.4,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        areas.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.dark),
            ),
          ),
          error: (_, _) => _AreasErro(
            onRetry: () => ref.invalidate(addressesProvider),
          ),
          data: (enderecos) {
            final ordenadas = _ordenadas(enderecos);
            final assinatura = ordenadas
                .map(
                  (endereco) =>
                      '${endereco.id}|${endereco.bairro}|${endereco.cidade}|${endereco.estado}|${endereco.raioAtuacaoKm}|${endereco.isPrincipal}',
                )
                .join(';');
            if (_areasPublicadas != assinatura) {
              _areasPublicadas = assinatura;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _publicarAreas(ordenadas);
              });
            }
            return Column(
              children: [
                if (ordenadas.isEmpty)
                  const _AreasVazio()
                else
                  for (final endereco in ordenadas)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _AreaCard(
                        endereco: endereco,
                        ocupado: _ocupadoId == endereco.id,
                        onEditar: () =>
                            _abrirFormulario(ordenadas, atual: endereco),
                        onRaioChanged: (raio) =>
                            _salvar(endereco.id, {'raio_atuacao_km': raio}),
                        onPrincipal: endereco.isPrincipal
                            ? null
                            : () => _salvar(endereco.id, {
                                'is_principal': true,
                              }),
                        onRemover: () => _remover(endereco),
                      ),
                    ),
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _ocupadoId == null
                        ? () => _abrirFormulario(ordenadas)
                        : null,
                    icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                    label: Text(
                      ordenadas.isEmpty
                          ? 'Cadastrar área principal'
                          : 'Adicionar outra área',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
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

class _AreaCard extends StatefulWidget {
  final AddressModel endereco;
  final bool ocupado;
  final VoidCallback onEditar;
  final Future<void> Function(int) onRaioChanged;
  final VoidCallback? onPrincipal;
  final VoidCallback onRemover;

  const _AreaCard({
    required this.endereco,
    required this.ocupado,
    required this.onEditar,
    required this.onRaioChanged,
    required this.onPrincipal,
    required this.onRemover,
  });

  @override
  State<_AreaCard> createState() => _AreaCardState();
}

class _AreaCardState extends State<_AreaCard> {
  late int _raio;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _raio = widget.endereco.raioAtuacaoKm;
  }

  @override
  void didUpdateWidget(_AreaCard old) {
    super.didUpdateWidget(old);
    if (old.endereco.raioAtuacaoKm != widget.endereco.raioAtuacaoKm) {
      _raio = widget.endereco.raioAtuacaoKm;
    }
  }

  bool get _busy => widget.ocupado || _saving;

  Future<void> _onRaioEnd(int raio) async {
    if (raio == widget.endereco.raioAtuacaoKm) return;
    setState(() => _saving = true);
    try {
      await widget.onRaioChanged(raio);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showOpcoes() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              _OpcaoSheet(
                icon: Icons.edit_outlined,
                label: 'Editar área',
                onTap: () {
                  Navigator.of(context).pop();
                  widget.onEditar();
                },
              ),
              if (widget.onPrincipal != null) ...[
                const Divider(height: 1),
                _OpcaoSheet(
                  icon: Icons.star_outline_rounded,
                  label: 'Tornar principal',
                  onTap: () {
                    Navigator.of(context).pop();
                    widget.onPrincipal!();
                  },
                ),
              ],
              const Divider(height: 1),
              _OpcaoSheet(
                icon: Icons.delete_outline_rounded,
                label: 'Remover área',
                cor: AppColors.error,
                onTap: () {
                  Navigator.of(context).pop();
                  widget.onRemover();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = [
      [widget.endereco.logradouro, widget.endereco.numero]
          .where((s) => s.isNotEmpty)
          .join(', '),
      widget.endereco.cidade,
    ].where((s) => s.isNotEmpty).join(' · ');

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Raio de atuação',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (_busy)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.dark,
                  ),
                )
              else
                Text(
                  '$_raio km',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _busy ? null : _showOpcoes,
                child: const Icon(
                  Icons.more_horiz_rounded,
                  size: 20,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 6,
              trackShape: const RoundedRectSliderTrackShape(),
              thumbShape: const _ThumbContornado(),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
            ),
            child: Slider(
              value: _raio.toDouble(),
              min: 1,
              max: 100,
              divisions: 99,
              activeColor: AppColors.dark,
              inactiveColor: AppColors.border,
              onChanged: _busy ? null : (v) => setState(() => _raio = v.round()),
              onChangeEnd: _busy ? null : (v) => _onRaioEnd(v.round()),
            ),
          ),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 13,
                color: AppColors.textTertiary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'A partir de $loc',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OpcaoSheet extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? cor;
  final VoidCallback onTap;
  const _OpcaoSheet({
    required this.icon,
    required this.label,
    required this.onTap,
    this.cor,
  });

  @override
  Widget build(BuildContext context) {
    final color = cor ?? AppColors.textPrimary;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color, size: 20),
      title: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color)),
      onTap: onTap,
    );
  }
}

class _AreasVazio extends StatelessWidget {
  const _AreasVazio();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Text(
        'Nenhuma área cadastrada. A primeira vira a área principal.',
        style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
      ),
    );
  }
}

class _AreasErro extends StatelessWidget {
  final VoidCallback onRetry;

  const _AreasErro({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Não foi possível carregar as áreas de atuação.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Tentar novamente'),
        ),
      ],
    );
  }
}

// ── Especialidade chip ────────────────────────────────────────────────────────
class _EspChip extends StatelessWidget {
  final String label;
  final bool selected;
  final WorkinIcons icone;
  final VoidCallback onTap;
  const _EspChip({
    required this.label,
    required this.selected,
    required this.icone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = selected ? Colors.white : AppColors.textPrimary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.dark : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.dark : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            WorkinIcon(icone, size: 14, color: iconColor),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── SecaoLabel ────────────────────────────────────────────────────────────────
class _CompletudeCard extends StatelessWidget {
  final int percentual;
  final String dica;

  const _CompletudeCard({required this.percentual, required this.dica});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Perfil $percentual% completo',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentual / 100,
              minHeight: 6,
              color: AppColors.dark,
              backgroundColor: AppColors.border,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            dica,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThumbContornado extends SliderComponentShape {
  const _ThumbContornado();

  static const double _raio = 12;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.fromRadius(_raio);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    canvas.drawCircle(center, _raio, Paint()..color = AppColors.surface);
    canvas.drawCircle(
      center,
      _raio - 1.5,
      Paint()
        ..color = AppColors.dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }
}

class _SecaoLabel extends StatelessWidget {
  const _SecaoLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
          letterSpacing: 0.8,
        ),
      );
}

