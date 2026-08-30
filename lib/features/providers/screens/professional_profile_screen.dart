import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/onboarding_progress.dart';
import '../../auth/providers/auth_provider.dart';
import '../../profile/screens/addresses_screen.dart' show addressesProvider;
import '../providers/provider_profile_provider.dart';
import '../services/provider_response_parser.dart';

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
  int _raioAtuacaoKm = 10;
  bool _loading = false;
  bool _initialized = false;
  bool _initializationScheduled = false;

  static const int _maxChars = 300;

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
    _sobreMimCtrl.text =
        (data['descricao'] ?? data['bio'] ?? data['sobre_mim'] ?? '')
            .toString();
    _profissaoCtrl.text = (data['profissao'] ?? data['categoria'] ?? '')
        .toString();
    final ids = data['categoria_ids'];
    final raio = data['raio_atuacao_km'];
    setState(() {
      _categoriaIds = ids is List
          ? ids.map((item) => item.toString()).toSet()
          : <String>{};
      _raioAtuacaoKm = raio is num ? raio.toInt() : _raioAtuacaoKm;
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
      await ApiClient.dio.put(
        '/providers/me',
        data: {
          'descricao': _sobreMimCtrl.text.trim(),
          'categoria_ids': _categoriaIds.toList(),
          'raio_atuacao_km': _raioAtuacaoKm,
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

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _abrirSeletorRaio() async {
    final resultado = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RaioAtuacaoSheet(raioInicial: _raioAtuacaoKm),
    );
    if (resultado != null && mounted) {
      setState(() => _raioAtuacaoKm = resultado);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final profileAsync = ref.watch(providerProfileProvider);
    final providerId = (profileAsync.valueOrNull)?['id']?.toString();
    final enderecos = ref.watch(addressesProvider).valueOrNull;
    final enderecoAtuacao = enderecos == null || enderecos.isEmpty
        ? null
        : enderecos.firstWhere(
            (e) => e.isPrincipal,
            orElse: () => enderecos.first,
          );

    profileAsync.whenData(_scheduleInitialization);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: widget.isOnboarding
          ? null
          : AppBar(
              backgroundColor: AppColors.surface,
              leading: BackButton(onPressed: () => context.pop()),
              title: const Column(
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
              centerTitle: true,
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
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
                        color: AppColors.dark,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Visualizar',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(height: 1),
              ),
            ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Onboarding progress ─────────────────────────────
                  if (widget.isOnboarding) ...[
                    const OnboardingProgress(step: 3, total: 3),
                    const SizedBox(height: 20),
                  ],

                  // ── Avatar + name ───────────────────────────────────
                  Center(
                    child: Column(
                      children: [
                        Stack(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.4,
                                  ),
                                  width: 3,
                                ),
                              ),
                              child: AppAvatar(
                                name: user?.nome ?? 'P',
                                imageUrl: user?.fotoPerfil,
                                radius: 48,
                              ),
                            ),
                            Positioned(
                              bottom: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => context.push('/profile/edit'),
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.remove_red_eye_outlined,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          user?.nome ?? '',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Profissão field inline
                        GestureDetector(
                          onTap: () => _showProfissaoEdit(context),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _profissaoCtrl.text.isEmpty
                                    ? 'Toque para adicionar profissão'
                                    : _profissaoCtrl.text,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: _profissaoCtrl.text.isEmpty
                                      ? AppColors.textTertiary
                                      : AppColors.textSecondary,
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
                        const SizedBox(height: 8),

                        // Badges
                        if (!widget.isOnboarding)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (user?.isVerificado == true)
                                _Badge(
                                  label: '✓ KYC APROVADO',
                                  color: AppColors.success,
                                ),
                              if (user?.isVerificado == true)
                                const SizedBox(width: 8),
                              profileAsync.whenOrNull(
                                    data: (d) {
                                      final avg = parseProviderDouble(
                                        d['avaliacao'] ?? d['media_avaliacao'],
                                      );
                                      if (avg <= 0) return null;
                                      return _Badge(
                                        label: '★ ${avg.toStringAsFixed(1)}',
                                        color: AppColors.warning,
                                      );
                                    },
                                  ) ??
                                  const SizedBox(),
                            ],
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Sobre mim ───────────────────────────────────────
                  Row(
                    children: [
                      const Text(
                        'Sobre mim',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${_sobreMimCtrl.text.length}/$_maxChars chars',
                        style: TextStyle(
                          fontSize: 11,
                          color: _sobreMimCtrl.text.length > _maxChars
                              ? AppColors.error
                              : AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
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
                  const SizedBox(height: 20),

                  // ── Especialidades ──────────────────────────────────
                  const Text(
                    'Especialidades',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Selecione as categorias de serviço que você oferece',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textTertiary,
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
                            child: CircularProgressIndicator(strokeWidth: 2),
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
                                onTap: () => _toggleCategoria(id),
                              );
                            }).toList(),
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  // ── Área de atuação ─────────────────────────────────
                  Row(
                    children: [
                      const Text(
                        'Área de atuação',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Raio de $_raioAtuacaoKm km',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: _abrirSeletorRaio,
                    child: Container(
                      height: 140,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          children: [
                            // Map placeholder
                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.primaryLight.withValues(
                                      alpha: 0.6,
                                    ),
                                    AppColors.infoLight.withValues(alpha: 0.6),
                                  ],
                                ),
                              ),
                            ),
                            // Grid lines (simulating map)
                            CustomPaint(
                              painter: _MapGridPainter(),
                              child: const SizedBox.expand(),
                            ),
                            // Coverage radius
                            Center(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: (24 + _raioAtuacaoKm * 1.1).clamp(
                                  40,
                                  180,
                                ),
                                height: (24 + _raioAtuacaoKm * 1.1).clamp(
                                  40,
                                  180,
                                ),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.primary.withValues(
                                    alpha: 0.12,
                                  ),
                                  border: Border.all(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.4,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // Center pin
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.my_location_rounded,
                                      size: 18,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Tap overlay
                            Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                color: Colors.white.withValues(alpha: 0.9),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      enderecoAtuacao == null
                                          ? 'Endereço não cadastrado'
                                          : [
                                              enderecoAtuacao.bairro,
                                              '${enderecoAtuacao.cidade}-${enderecoAtuacao.estado}',
                                            ].where((p) => p.trim().isNotEmpty).join(' · '),
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      'Raio de $_raioAtuacaoKm km · Toque para alterar',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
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
                      backgroundColor: AppColors.primary,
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
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                widget.isOnboarding
                                    ? 'Salvar e avançar'
                                    : 'Salvar alterações',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                widget.isOnboarding
                                    ? Icons.arrow_forward_rounded
                                    : Icons.check_rounded,
                                size: 16,
                              ),
                            ],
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
                      color: AppColors.primary,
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
                    backgroundColor: AppColors.primary,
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

// ── Raio de atuação sheet ─────────────────────────────────────────────────────
class _RaioAtuacaoSheet extends StatefulWidget {
  final int raioInicial;
  const _RaioAtuacaoSheet({required this.raioInicial});

  @override
  State<_RaioAtuacaoSheet> createState() => _RaioAtuacaoSheetState();
}

class _RaioAtuacaoSheetState extends State<_RaioAtuacaoSheet> {
  late int _raio;

  @override
  void initState() {
    super.initState();
    _raio = widget.raioInicial;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
            Row(
              children: [
                const Text(
                  'Raio de atuação',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'A partir do seu endereço cadastrado, até quantos km você atende clientes?',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              '$_raio km',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
            Slider(
              value: _raio.toDouble(),
              min: 1,
              max: 100,
              divisions: 99,
              activeColor: AppColors.primary,
              label: '$_raio km',
              onChanged: (v) => setState(() => _raio = v.round()),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text(
                  '1 km',
                  style: TextStyle(fontSize: 11, color: AppColors.textTertiary),
                ),
                Text(
                  '100 km',
                  style: TextStyle(fontSize: 11, color: AppColors.textTertiary),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(_raio),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Salvar',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Especialidade chip ────────────────────────────────────────────────────────
class _EspChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _EspChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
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
            if (selected) ...[
              const Icon(Icons.check_rounded, size: 14, color: Colors.white),
              const SizedBox(width: 6),
            ],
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

// ── Badge ─────────────────────────────────────────────────────────────────────
class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

// ── Map grid painter ──────────────────────────────────────────────────────────
class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blue.withValues(alpha: 0.06)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 30) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    // Simulated road lines
    final roadPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(0, size.height * 0.4),
      Offset(size.width, size.height * 0.35),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.3, 0),
      Offset(size.width * 0.4, size.height),
      roadPaint,
    );
    final roadPaint2 = Paint()
      ..color = Colors.white.withValues(alpha: 0.3)
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(0, size.height * 0.7),
      Offset(size.width * 0.6, size.height * 0.65),
      roadPaint2,
    );
  }

  @override
  bool shouldRepaint(_MapGridPainter _) => false;
}
