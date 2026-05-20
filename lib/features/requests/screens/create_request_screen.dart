import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';

final categoriesProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final res = await ApiClient.dio.get('/categories');
  final data = res.data['data'] ?? res.data;
  final list = data is Map ? data['categories'] ?? data['data'] ?? [] : data;
  return (list as List<dynamic>)
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();
});

final addressesProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final res = await ApiClient.dio.get('/addresses');
  final data = res.data['data'] ?? res.data;
  final list = data is Map ? data['addresses'] ?? data['data'] ?? [] : data;
  return (list as List<dynamic>)
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();
});

class CreateRequestScreen extends ConsumerStatefulWidget {
  const CreateRequestScreen({super.key});

  @override
  ConsumerState<CreateRequestScreen> createState() =>
      _CreateRequestScreenState();
}

class _CreateRequestScreenState extends ConsumerState<CreateRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String? _categoriaId;
  String? _enderecoId;
  String _urgencia = 'MEDIA';
  bool _isLoading = false;
  int _descLen = 0;

  @override
  void initState() {
    super.initState();
    _descCtrl.addListener(
      () => setState(() => _descLen = _descCtrl.text.length),
    );
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoriaId == null) {
      _showSnack('Selecione uma categoria');
      return;
    }
    if (_enderecoId == null) {
      _showSnack('Selecione um endereço');
      return;
    }
    setState(() => _isLoading = true);
    try {
      final res = await ApiClient.dio.post(
        '/requests',
        data: {
          'titulo': _tituloCtrl.text.trim(),
          'descricao': _descCtrl.text.trim(),
          'categoria_id': _categoriaId,
          'endereco_id': _enderecoId,
          'urgencia': _urgencia,
        },
      );
      if (mounted) {
        final data = res.data['data'] ?? res.data;
        final id = (data['request'] ?? data)['id'];
        context.pushReplacement('/client/requests/$id');
      }
    } catch (e) {
      if (mounted) _showSnack(e.toString(), isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.error : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final addressesAsync = ref.watch(addressesProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(
          onPressed: () => context.pop(),
          color: AppColors.textPrimary,
        ),
        title: Column(
          children: [
            const Text(
              'Nova solicitação',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const Text(
              'Etapa 2 de 3',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close_rounded, color: AppColors.textPrimary),
            onPressed: () => context.go('/client'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            // Headline
            const Text(
              'Conte para a gente o\nque você precisa.',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                height: 1.2,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 24),

            // ── TÍTULO ────────────────────────────────────
            const _FieldLabel('TÍTULO'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _tituloCtrl,
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 15),
              decoration: _inputDecoration('Instalar chuveiro elétrico'),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Informe o título' : null,
            ),
            const SizedBox(height: 20),

            // ── CATEGORIA ─────────────────────────────────
            const _FieldLabel('CATEGORIA'),
            const SizedBox(height: 8),
            categoriesAsync.when(
              loading: () => const SizedBox(
                height: 44,
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 2,
                  ),
                ),
              ),
              error: (e, _) => _LoadInlineError(
                message: 'Erro ao carregar categorias',
                onRetry: () => ref.invalidate(categoriesProvider),
              ),
              data: (cats) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: cats.map((c) {
                  final sel = _categoriaId == c['id'];
                  return GestureDetector(
                    onTap: () => setState(() {
                      _categoriaId = c['id'] as String;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: sel ? AppColors.primary : AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: sel ? AppColors.primary : AppColors.border,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _iconForCat(c['nome'] as String? ?? ''),
                            size: 14,
                            color: sel
                                ? AppColors.dark
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            c['nome'] as String? ?? '',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: sel
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                              color: sel
                                  ? AppColors.dark
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),

            // ── DESCRIÇÃO ─────────────────────────────────
            Row(
              children: [
                const _FieldLabel('DESCRIÇÃO'),
                const Spacer(),
                Text(
                  '$_descLen/500',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _descCtrl,
              maxLines: 5,
              maxLength: 500,
              style: const TextStyle(fontSize: 14, height: 1.5),
              decoration: _inputDecoration(
                'Descreva com detalhes o que precisa ser feito, materiais necessários, etc.',
              ).copyWith(counterText: ''),
              validator: (v) =>
                  (v == null || v.length < 10) ? 'Mínimo 10 caracteres' : null,
            ),
            const SizedBox(height: 20),

            // ── URGÊNCIA ──────────────────────────────────
            const _FieldLabel('URGÊNCIA'),
            const SizedBox(height: 8),
            Row(
              children: [
                _UrgCard(
                  value: 'BAIXA',
                  label: 'Baixa',
                  sub: 'na semana',
                  dot: Colors.transparent,
                  dotBorder: AppColors.border,
                  groupValue: _urgencia,
                  onTap: (v) => setState(() => _urgencia = v),
                ),
                const SizedBox(width: 8),
                _UrgCard(
                  value: 'MEDIA',
                  label: 'Média',
                  sub: '2-3 dias',
                  dot: AppColors.primary,
                  dotBorder: AppColors.primary,
                  groupValue: _urgencia,
                  onTap: (v) => setState(() => _urgencia = v),
                ),
                const SizedBox(width: 8),
                _UrgCard(
                  value: 'ALTA',
                  label: 'Alta',
                  sub: 'urgente',
                  dot: AppColors.error,
                  dotBorder: AppColors.error,
                  groupValue: _urgencia,
                  onTap: (v) => setState(() => _urgencia = v),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ── ENDEREÇO ──────────────────────────────────
            const _FieldLabel('ENDEREÇO'),
            const SizedBox(height: 8),
            addressesAsync.when(
              loading: () => const SizedBox(
                height: 56,
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 2,
                  ),
                ),
              ),
              error: (e, _) => _LoadInlineError(
                message: 'Erro ao carregar enderecos',
                onRetry: () => ref.invalidate(addressesProvider),
              ),
              data: (addrs) {
                if (addrs.isEmpty) {
                  return _AddAddressCard(
                    onTap: () async {
                      await context.push('/profile/addresses');
                      ref.invalidate(addressesProvider);
                    },
                  );
                }
                return Column(
                  children: [
                    ...addrs.map((a) {
                      final sel = _enderecoId == a['id'];
                      final label = a['rua'] != null
                          ? '${a['rua']}, ${a['numero']}'
                          : 'Endereço';
                      final sub = a['bairro'] != null
                          ? '${a['bairro']} · ${a['cidade']}'
                          : '';
                      return GestureDetector(
                        onTap: () => setState(() {
                          _enderecoId = a['id'] as String;
                        }),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: sel ? AppColors.dark : AppColors.border,
                              width: sel ? 1.5 : 1,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            color: AppColors.surface,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: sel
                                      ? AppColors.dark
                                      : AppColors.background,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.location_on_rounded,
                                  size: 18,
                                  color: sel
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Casa',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: sel
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      '$label · $sub',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: sel
                                    ? AppColors.textPrimary
                                    : AppColors.textTertiary,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
            const SizedBox(height: 32),

            // ── Botões ────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => context.pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Voltar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Publicar solicitação →',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textTertiary, fontSize: 14),
    filled: true,
    fillColor: AppColors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.primary, width: 2),
    ),
  );

  IconData _iconForCat(String name) {
    final n = name.toLowerCase();
    if (n.contains('elétri')) return Icons.bolt_rounded;
    if (n.contains('encana')) return Icons.plumbing_rounded;
    if (n.contains('reform')) return Icons.home_repair_service_rounded;
    if (n.contains('limpez')) return Icons.cleaning_services_rounded;
    if (n.contains('pintur')) return Icons.format_paint_rounded;
    if (n.contains('jardin')) return Icons.yard_rounded;
    if (n.contains('marce')) return Icons.carpenter_rounded;
    return Icons.construction_rounded;
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: AppColors.textSecondary,
      letterSpacing: 0.8,
    ),
  );
}

class _LoadInlineError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _LoadInlineError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: AppColors.error,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.error,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Tentar')),
        ],
      ),
    );
  }
}

class _UrgCard extends StatelessWidget {
  final String value, label, sub;
  final Color dot, dotBorder;
  final String groupValue;
  final void Function(String) onTap;

  const _UrgCard({
    required this.value,
    required this.label,
    required this.sub,
    required this.dot,
    required this.dotBorder,
    required this.groupValue,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final sel = value == groupValue;
    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: sel ? AppColors.dark : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: sel ? AppColors.dark : AppColors.border,
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: sel ? dot : Colors.transparent,
                  border: Border.all(
                    color: sel ? dotBorder : AppColors.border,
                    width: 1.5,
                  ),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: sel ? Colors.white : AppColors.textPrimary,
                ),
              ),
              Text(
                sub,
                style: TextStyle(
                  fontSize: 10,
                  color: sel ? Colors.white60 : AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddAddressCard extends StatelessWidget {
  final VoidCallback onTap;
  const _AddAddressCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border, style: BorderStyle.solid),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.add_location_alt_outlined,
              color: AppColors.primary,
            ),
            const SizedBox(width: 12),
            const Text(
              'Adicionar endereço',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
