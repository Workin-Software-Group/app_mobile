import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';

// ── Model ─────────────────────────────────────────────────────────────────────
class AddressModel {
  final String id;
  final String apelido;
  final String logradouro;
  final String numero;
  final String? complemento;
  final String bairro;
  final String cidade;
  final String estado;
  final String cep;
  final bool isPrincipal;

  const AddressModel({
    required this.id,
    required this.apelido,
    required this.logradouro,
    required this.numero,
    this.complemento,
    required this.bairro,
    required this.cidade,
    required this.estado,
    required this.cep,
    this.isPrincipal = false,
  });

  factory AddressModel.fromJson(Map<String, dynamic> j) => AddressModel(
    id: j['id'] ?? '',
    apelido: (j['apelido'] ??
            j['label'] ??
            j['nome'] ??
            j['name'] ??
            'Endereço')
        .toString(),
    logradouro: j['logradouro'] ?? j['rua'] ?? '',
    numero: j['numero'] ?? '',
    complemento: j['complemento'],
    bairro: j['bairro'] ?? '',
    cidade: j['cidade'] ?? '',
    estado: j['estado'] ?? '',
    cep: j['cep'] ?? '',
    isPrincipal: _asBool(j['is_principal'] ?? j['principal']),
  );

  static bool _asBool(dynamic value) =>
      value == true || value == 1 || value?.toString().toLowerCase() == 'true';

  String get fullAddress =>
      '$logradouro, $numero${complemento != null ? ' · $complemento' : ''} · $bairro · $cidade-$estado · $cep';
  String get shortAddress => '$logradouro, $numero · $bairro · $cidade-$estado';
}

// ── Provider ──────────────────────────────────────────────────────────────────
final addressesProvider = FutureProvider<List<AddressModel>>((ref) async {
  final res = await ApiClient.dio.get('/addresses');
  final data = res.data['data'] ?? res.data;
  final list = data is Map ? data['addresses'] ?? data['data'] ?? [] : data;
  return (list as List)
      .map((e) => AddressModel.fromJson(e as Map<String, dynamic>))
      .toList();
});

// ── Screen ────────────────────────────────────────────────────────────────────
class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});

  static const _emojiMap = {
    'casa': '🏠',
    'home': '🏠',
    'trabalho': '🏢',
    'work': '🏢',
    'escritório': '🏢',
    'pais': '👴',
    'familia': '👨‍👩‍👧',
    'academia': '🏋️',
    'mercado': '🛒',
  };

  static String _emoji(String apelido) {
    final lower = apelido.toLowerCase();
    for (final entry in _emojiMap.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }
    return '📍';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addressesAsync = ref.watch(addressesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text(
          'Meus endereços',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: addressesAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (e, _) => _AddressesLoadError(
          message: e.toString(),
          onRetry: () => ref.invalidate(addressesProvider),
        ),
        data: (addresses) => Column(
          children: [
            Expanded(
              child: addresses.isEmpty
                  ? _EmptyAddresses()
                  : RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: () => ref.refresh(addressesProvider.future),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        children: [
                          Text(
                            '${addresses.length} cadastrado${addresses.length != 1 ? 's' : ''}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...addresses.map(
                            (addr) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _AddressCard(
                                address: addr,
                                emoji: _emoji(addr.apelido),
                                onEdit: () => _showAddressSheet(
                                  context,
                                  ref,
                                  address: addr,
                                ),
                                onRemove: () =>
                                    _confirmRemove(context, ref, addr),
                              ),
                            ),
                          ),
                          const SizedBox(height: 80),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddressSheet(context, ref),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text(
          'Adicionar novo endereço',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    WidgetRef ref,
    AddressModel addr,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Remover "${addr.apelido}"?',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        content: const Text('Esta ação não pode ser desfeita.'),
        actions: [
          TextButton(
            onPressed: () => ctx.pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => ctx.pop(true),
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
    if (ok == true) {
      try {
        await ApiClient.dio.delete('/addresses/${addr.id}');
        ref.invalidate(addressesProvider);
      } catch (_) {}
    }
  }

  void _showAddressSheet(
    BuildContext context,
    WidgetRef ref, {
    AddressModel? address,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddressFormSheet(
        address: address,
        onSaved: () {
          ref.invalidate(addressesProvider);
          ref.read(addressesProvider.future);
        },
      ),
    );
  }
}

// ── Address card ──────────────────────────────────────────────────────────────
class _AddressCard extends StatelessWidget {
  final AddressModel address;
  final String emoji;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  const _AddressCard({
    required this.address,
    required this.emoji,
    required this.onEdit,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: address.isPrincipal
            ? AppColors.primaryLight.withValues(alpha: 0.5)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: address.isPrincipal
              ? AppColors.primary.withValues(alpha: 0.3)
              : AppColors.border,
          width: address.isPrincipal ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Text(
                address.apelido,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              if (address.isPrincipal)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'PRINCIPAL',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            address.shortAddress,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _ActionChip(
                label: 'Editar',
                icon: Icons.edit_outlined,
                onTap: onEdit,
              ),
              const SizedBox(width: 8),
              _ActionChip(
                label: 'Remover',
                icon: Icons.delete_outline_rounded,
                onTap: onRemove,
                isDestructive: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool isDestructive;
  const _ActionChip({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? AppColors.error : AppColors.textSecondary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDestructive ? AppColors.errorLight : AppColors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDestructive
                ? AppColors.error.withValues(alpha: 0.3)
                : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────
class _EmptyAddresses extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.location_off_outlined,
                size: 38,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Nenhum endereço',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              'Adicione um endereço para facilitar suas solicitações de serviço.',
              style: TextStyle(color: AppColors.textSecondary, height: 1.5),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _AddressesLoadError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _AddressesLoadError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.wifi_off_rounded,
                color: AppColors.error,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Nao foi possivel carregar',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Tentar novamente'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Address form sheet ────────────────────────────────────────────────────────
class _AddressFormSheet extends StatefulWidget {
  final AddressModel? address;
  final VoidCallback onSaved;
  const _AddressFormSheet({this.address, required this.onSaved});

  @override
  State<_AddressFormSheet> createState() => _AddressFormSheetState();
}

class _AddressFormSheetState extends State<_AddressFormSheet> {
  late final TextEditingController _apelidoCtrl;
  late final TextEditingController _cepCtrl;
  late final TextEditingController _logradouroCtrl;
  late final TextEditingController _numeroCtrl;
  late final TextEditingController _complementoCtrl;
  late final TextEditingController _bairroCtrl;
  late final TextEditingController _cidadeCtrl;
  late final TextEditingController _estadoCtrl;
  bool _isPrincipal = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final a = widget.address;
    _apelidoCtrl = TextEditingController(text: a?.apelido ?? '');
    _cepCtrl = TextEditingController(text: a?.cep ?? '');
    _logradouroCtrl = TextEditingController(text: a?.logradouro ?? '');
    _numeroCtrl = TextEditingController(text: a?.numero ?? '');
    _complementoCtrl = TextEditingController(text: a?.complemento ?? '');
    _bairroCtrl = TextEditingController(text: a?.bairro ?? '');
    _cidadeCtrl = TextEditingController(text: a?.cidade ?? '');
    _estadoCtrl = TextEditingController(text: a?.estado ?? '');
    _isPrincipal = a?.isPrincipal ?? false;
  }

  @override
  void dispose() {
    for (final c in [
      _apelidoCtrl,
      _cepCtrl,
      _logradouroCtrl,
      _numeroCtrl,
      _complementoCtrl,
      _bairroCtrl,
      _cidadeCtrl,
      _estadoCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final requiredFields = {
      'CEP': _cepCtrl.text,
      'Logradouro': _logradouroCtrl.text,
      'Numero': _numeroCtrl.text,
      'Bairro': _bairroCtrl.text,
      'Cidade': _cidadeCtrl.text,
      'Estado': _estadoCtrl.text,
    };
    final missing = requiredFields.entries
        .where((entry) => entry.value.trim().isEmpty)
        .map((entry) => entry.key)
        .toList();
    if (missing.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Preencha: ${missing.join(', ')}'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final body = {
        // O apelido identifica o endereço nas solicitações (ex.: Casa,
        // Trabalho). Sem enviá-lo, a API aplica o valor padrão "Endereço".
        'apelido': _apelidoCtrl.text.trim(),
        'is_principal': _isPrincipal,
        'rua': _logradouroCtrl.text.trim(),
        'numero': _numeroCtrl.text.trim(),
        'complemento': _complementoCtrl.text.trim(),
        'bairro': _bairroCtrl.text.trim(),
        'cidade': _cidadeCtrl.text.trim(),
        'estado': _estadoCtrl.text.trim(),
        'cep': _cepCtrl.text.trim(),
      };
      if (widget.address != null) {
        await ApiClient.dio.put('/addresses/${widget.address!.id}', data: body);
      } else {
        await ApiClient.dio.post('/addresses', data: body);
      }
      widget.onSaved();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      maxChildSize: 0.97,
      minChildSize: 0.5,
      builder: (ctx, scroll) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text(
                    widget.address != null
                        ? 'Editar endereço'
                        : 'Novo endereço',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                children: [
                  _SheetField(
                    label: 'APELIDO (ex: Casa, Trabalho)',
                    ctrl: _apelidoCtrl,
                    hint: 'Casa',
                    icon: Icons.label_outline_rounded,
                  ),
                  const SizedBox(height: 14),
                  _SheetField(
                    label: 'CEP',
                    ctrl: _cepCtrl,
                    hint: '00000-000',
                    icon: Icons.pin_outlined,
                    keyboard: TextInputType.number,
                  ),
                  const SizedBox(height: 14),
                  _SheetField(
                    label: 'LOGRADOURO',
                    ctrl: _logradouroCtrl,
                    hint: 'Rua, Avenida...',
                    icon: Icons.signpost_outlined,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: _SheetField(
                          label: 'NÚMERO',
                          ctrl: _numeroCtrl,
                          hint: '100',
                          icon: Icons.tag_rounded,
                          keyboard: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: _SheetField(
                          label: 'COMPLEMENTO',
                          ctrl: _complementoCtrl,
                          hint: 'Apto, Sala...',
                          icon: Icons.domain_outlined,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _SheetField(
                    label: 'BAIRRO',
                    ctrl: _bairroCtrl,
                    hint: 'Nome do bairro',
                    icon: Icons.location_city_outlined,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: _SheetField(
                          label: 'CIDADE',
                          ctrl: _cidadeCtrl,
                          hint: 'São Paulo',
                          icon: Icons.apartment_outlined,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: _SheetField(
                          label: 'ESTADO',
                          ctrl: _estadoCtrl,
                          hint: 'SP',
                          icon: Icons.map_outlined,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Principal toggle
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.home_outlined,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Definir como principal',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                'Usado por padrão nas solicitações',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _isPrincipal,
                          onChanged: (v) => setState(() => _isPrincipal = v),
                          activeTrackColor: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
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
                  onPressed: _loading ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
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
                          widget.address != null
                              ? 'Salvar endereço'
                              : 'Adicionar endereço',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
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

class _SheetField extends StatelessWidget {
  final String label;
  final TextEditingController ctrl;
  final String hint;
  final IconData icon;
  final TextInputType? keyboard;

  const _SheetField({
    required this.label,
    required this.ctrl,
    required this.hint,
    required this.icon,
    this.keyboard,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: keyboard,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: 17, color: AppColors.textTertiary),
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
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
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
