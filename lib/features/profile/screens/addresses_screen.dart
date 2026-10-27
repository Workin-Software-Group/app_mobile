import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/unidades_federativas.dart';
import '../../../core/network/api_client.dart';
import '../raio_atuacao_local.dart';
import '../services/profile_response_parser.dart';
import '../../auth/providers/auth_provider.dart';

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
  final int raioAtuacaoKm;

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
    this.raioAtuacaoKm = 10,
  });

  factory AddressModel.fromJson(Map<String, dynamic> j) => AddressModel(
    id: profileString(j['id']),
    apelido: profileString(
      j['apelido'] ?? j['label'] ?? j['nome'] ?? j['name'],
      fallback: 'Endereço',
    ),
    logradouro: profileString(j['logradouro'] ?? j['rua']),
    numero: profileString(j['numero']),
    complemento: profileNullableString(j['complemento']),
    bairro: profileString(j['bairro']),
    cidade: profileString(j['cidade']),
    estado: profileString(j['estado']),
    cep: profileString(j['cep']),
    isPrincipal: profileBool(j['is_principal'] ?? j['principal']),
    raioAtuacaoKm: raioAtuacaoDe(j['raio_atuacao_km']),
  );

  String get fullAddress =>
      '$logradouro, $numero${complemento != null ? ' · $complemento' : ''} · $bairro · $cidade-$estado · $cep';
  String get shortAddress => '$logradouro, $numero · $bairro · $cidade-$estado';

  String get localResumo {
    final cidadeEstado = [
      cidade.trim(),
      estado.trim(),
    ].where((parte) => parte.isNotEmpty).join('-');
    return [
      bairro.trim(),
      cidadeEstado,
    ].where((parte) => parte.isNotEmpty).join(' · ');
  }

  AddressModel comRaio(int raio) => AddressModel(
    id: id,
    apelido: apelido,
    logradouro: logradouro,
    numero: numero,
    complemento: complemento,
    bairro: bairro,
    cidade: cidade,
    estado: estado,
    cep: cep,
    isPrincipal: isPrincipal,
    raioAtuacaoKm: raio,
  );
}

Future<void> lembrarRaioDaResposta(
  Object? data,
  int km, {
  String? enderecoId,
}) async {
  final corpo = data is Map ? (data['data'] ?? data) : null;
  final id = corpo is Map
      ? profileString(corpo['id'], fallback: enderecoId ?? '')
      : (enderecoId ?? '');
  if (id.isEmpty) return;
  await RaiosAtuacaoLocal.gravar(
    id,
    km,
    confirmado: RaiosAtuacaoLocal.respostaConfirmou(data, km),
  );
}

void mostrarFormularioEndereco(
  BuildContext context,
  WidgetRef ref, {
  AddressModel? address,
  bool mostrarRaio = false,
  bool principalInicial = false,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddressFormSheet(
      address: address,
      mostrarRaio: mostrarRaio,
      principalInicial: principalInicial,
      onSaved: () => ref.invalidate(addressesProvider),
    ),
  );
}

// ── Provider ──────────────────────────────────────────────────────────────────
final addressesProvider = FutureProvider<List<AddressModel>>((ref) async {
  ref.watch(authProvider.select((state) => state.user?.id));
  final res = await ApiClient.dio.get('/addresses');
  final itens = profileListFromResponse(res.data, 'addresses');
  final locais = await RaiosAtuacaoLocal.ler();
  return [
    for (final item in itens)
      _enderecoComRaio(item, locais),
  ];
});

AddressModel _enderecoComRaio(
  Map<String, dynamic> item,
  Map<String, RaioGuardado> locais,
) {
  final endereco = AddressModel.fromJson(item);
  final raio = RaiosAtuacaoLocal.escolher(
    id: endereco.id,
    json: item,
    locais: locais,
    padrao: endereco.raioAtuacaoKm,
  );
  return raio == endereco.raioAtuacaoKm ? endereco : endereco.comRaio(raio);
}

// ── Screen ────────────────────────────────────────────────────────────────────
class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});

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
        error: (_, _) => _AddressesLoadError(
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
        await ApiClient.dio.delete(
          '/addresses/${Uri.encodeComponent(addr.id)}',
        );
        ref.invalidate(addressesProvider);
      } catch (_) {
        if (context.mounted) _showProfileActionError(context);
      }
    }
  }

  void _showAddressSheet(
    BuildContext context,
    WidgetRef ref, {
    AddressModel? address,
  }) {
    mostrarFormularioEndereco(context, ref, address: address);
  }
}

// ── Address card ──────────────────────────────────────────────────────────────
class _AddressCard extends StatelessWidget {
  final AddressModel address;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  const _AddressCard({
    required this.address,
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
  final VoidCallback onRetry;

  const _AddressesLoadError({required this.onRetry});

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
  final bool mostrarRaio;
  final bool principalInicial;

  const _AddressFormSheet({
    this.address,
    required this.onSaved,
    this.mostrarRaio = false,
    this.principalInicial = false,
  });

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
  late final ValueNotifier<int> _raio;
  bool _buscandoCep = false;
  String? _cepErro;
  String? _ultimoCepBuscado;
  final _numeroFocus = FocusNode();
  final _mascaraCep = MaskTextInputFormatter(
    mask: '#####-###',
    filter: {'#': RegExp(r'[0-9]')},
  );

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
    _isPrincipal = a?.isPrincipal ?? widget.principalInicial;
    _raio = ValueNotifier(raioAtuacaoDe(a?.raioAtuacaoKm ?? 10));
    if (_cepCtrl.text.isNotEmpty) {
      _ultimoCepBuscado = _somenteDigitos(_cepCtrl.text);
    }
    _cepCtrl.addListener(_onCepAlterado);
  }

  @override
  void dispose() {
    _cepCtrl.removeListener(_onCepAlterado);
    _raio.dispose();
    _numeroFocus.dispose();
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

  String _somenteDigitos(String value) => value.replaceAll(RegExp(r'\D'), '');

  void _onCepAlterado() {
    final digitos = _somenteDigitos(_cepCtrl.text);
    if (digitos.length < 8) {
      if (_cepErro != null) setState(() => _cepErro = null);
      return;
    }
    if (digitos == _ultimoCepBuscado) return;
    _ultimoCepBuscado = digitos;
    _buscarCep(digitos);
  }

  Future<void> _buscarCep(String cep) async {
    setState(() {
      _buscandoCep = true;
      _cepErro = null;
    });
    try {
      final resposta = await Dio().get('https://viacep.com.br/ws/$cep/json/');
      final dados = resposta.data;
      if (dados is! Map || dados['erro'].toString() == 'true') {
        if (mounted) setState(() => _cepErro = 'CEP não encontrado');
        return;
      }
      _logradouroCtrl.text = dados['logradouro'] ?? '';
      _bairroCtrl.text = dados['bairro'] ?? '';
      _cidadeCtrl.text = dados['localidade'] ?? '';
      _estadoCtrl.text = dados['uf'] ?? '';
      if (mounted) FocusScope.of(context).requestFocus(_numeroFocus);
    } catch (_) {
      if (mounted) setState(() => _cepErro = 'Não foi possível buscar o CEP');
    } finally {
      if (mounted) setState(() => _buscandoCep = false);
    }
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

    if (_somenteDigitos(_cepCtrl.text).length != 8) {
      setState(() => _cepErro = 'CEP inválido');
      return;
    }
    final uf = normalizarUf(_estadoCtrl.text);
    if (uf == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe a sigla do estado, como SP'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final body = {
        'apelido': _apelidoCtrl.text.trim().isEmpty
            ? 'Endereço'
            : _apelidoCtrl.text.trim(),
        'rua': _logradouroCtrl.text.trim(),
        'numero': _numeroCtrl.text.trim(),
        'complemento': _complementoCtrl.text.trim(),
        'bairro': _bairroCtrl.text.trim(),
        'cidade': _cidadeCtrl.text.trim(),
        'estado': uf,
        'cep': _cepCtrl.text.trim(),
        'is_principal': _isPrincipal,
        if (widget.mostrarRaio) 'raio_atuacao_km': _raio.value,
      };
      final Response<dynamic> resposta;
      if (widget.address != null) {
        resposta = await ApiClient.dio.put(
          '/addresses/${Uri.encodeComponent(widget.address!.id)}',
          data: body,
        );
      } else {
        resposta = await ApiClient.dio.post('/addresses', data: body);
      }
      if (widget.mostrarRaio) {
        await lembrarRaioDaResposta(
          resposta.data,
          _raio.value,
          enderecoId: widget.address?.id,
        );
      }
      widget.onSaved();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Nao foi possivel salvar o endereco.'),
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
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    return DraggableScrollableSheet(
      initialChildSize: keyboardOpen ? 0.97 : 0.92,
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
                        ? (widget.mostrarRaio
                              ? 'Editar área de atuação'
                              : 'Editar endereço')
                        : (widget.mostrarRaio
                              ? 'Nova área de atuação'
                              : 'Novo endereço'),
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
                    inputFormatters: [_mascaraCep],
                    errorText: _cepErro,
                    suffixIcon: _buscandoCep
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                            ),
                          )
                        : null,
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
                          focusNode: _numeroFocus,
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
                  if (widget.mostrarRaio) ...[
                    const SizedBox(height: 16),
                    _RaioCampo(raio: _raio),
                  ],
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
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.mostrarRaio
                                    ? 'Definir como área principal'
                                    : 'Definir como principal',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                widget.mostrarRaio
                                    ? 'É a região em que você atende primeiro'
                                    : 'Usado por padrão nas solicitações',
                                style: const TextStyle(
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
                  SizedBox(
                    height: 80 + MediaQuery.of(context).viewInsets.bottom,
                  ),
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
                          widget.mostrarRaio
                              ? (widget.address != null
                                    ? 'Salvar área'
                                    : 'Adicionar área')
                              : (widget.address != null
                                    ? 'Salvar endereço'
                                    : 'Adicionar endereço'),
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

class _RaioCampo extends StatelessWidget {
  final ValueNotifier<int> raio;

  const _RaioCampo({required this.raio});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: raio,
      builder: (context, valor, _) {
        return Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'RAIO DE ATUAÇÃO',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$valor km',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              Slider(
                value: valor.toDouble(),
                min: 1,
                max: 100,
                divisions: 99,
                activeColor: AppColors.primary,
                label: '$valor km',
                onChanged: (novo) => raio.value = novo.round(),
              ),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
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
            ],
          ),
        );
      },
    );
  }
}

class _SheetField extends StatelessWidget {
  final String label;
  final TextEditingController ctrl;
  final String hint;
  final IconData icon;
  final TextInputType? keyboard;
  final List<TextInputFormatter>? inputFormatters;
  final FocusNode? focusNode;
  final Widget? suffixIcon;
  final String? errorText;

  const _SheetField({
    required this.label,
    required this.ctrl,
    required this.hint,
    required this.icon,
    this.keyboard,
    this.inputFormatters,
    this.focusNode,
    this.suffixIcon,
    this.errorText,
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
          focusNode: focusNode,
          keyboardType: keyboard,
          inputFormatters: inputFormatters,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            prefixIcon: Icon(icon, size: 17, color: AppColors.textTertiary),
            suffixIcon: suffixIcon,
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

void _showProfileActionError(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Nao foi possivel concluir a operacao.'),
      backgroundColor: AppColors.error,
    ),
  );
}
