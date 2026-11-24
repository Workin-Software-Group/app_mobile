import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/document_validators.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/voice_input_button.dart';
import '../../auth/models/user_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../providers/providers/provider_profile_provider.dart';
import '../services/foto_perfil_service.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late TextEditingController _nomeCtrl;
  late TextEditingController _telefoneCtrl;
  bool _loading = false;
  bool _changed = false;
  bool _photoLoading = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _nomeCtrl = TextEditingController(text: user?.nome ?? '');
    _telefoneCtrl = TextEditingController(text: user?.telefone ?? '');
    _nomeCtrl.addListener(_onChanged);
    _telefoneCtrl.addListener(_onChanged);
  }

  void _onChanged() => setState(() => _changed = true);

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _telefoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nomeCtrl.text.trim().isEmpty) {
      _snack('O nome não pode ser vazio', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      final res = await ApiClient.dio.put(
        '/users/me',
        data: {
          'nome': _nomeCtrl.text.trim(),
          if (_telefoneCtrl.text.trim().isNotEmpty)
            'telefone': _telefoneCtrl.text.trim(),
        },
      );
      final data = res.data['data'] ?? res.data;
      final updated = UserModel.fromJson(data);
      ref.read(authProvider.notifier).updateUser(updated);
      _snack('Perfil atualizado com sucesso!');
      if (mounted) context.pop();
    } catch (_) {
      _snack('Nao foi possivel atualizar o perfil.', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showPhotoPicker() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.primary,
                ),
                title: const Text('Escolher da galeria'),
                onTap: () => ctx.pop(ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_camera_outlined,
                  color: AppColors.primary,
                ),
                title: const Text('Tirar foto'),
                onTap: () => ctx.pop(ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    await _pickAndSavePhoto(source);
  }

  Future<void> _pickAndSavePhoto(ImageSource source) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    try {
      final picker = ImagePicker();
      final photo = await picker.pickImage(
        source: source,
        maxWidth: 900,
        maxHeight: 900,
        imageQuality: 82,
      );
      if (photo == null) return;

      setState(() => _photoLoading = true);
      final savedPhotoPath = await _enviarFotoPerfil(photo);
      final res = await ApiClient.dio.put(
        '/users/me',
        data: {
          'nome': user.nome,
          'telefone': user.telefone,
          'foto_perfil': savedPhotoPath,
        },
      );
      final data = res.data['data'] ?? res.data;
      final updated = UserModel.fromJson(data);
      ref.read(authProvider.notifier).updateUser(updated);
      _snack('Foto de perfil atualizada!');
    } catch (_) {
      _snack('Nao foi possivel atualizar a foto.', error: true);
    } finally {
      if (mounted) setState(() => _photoLoading = false);
    }
  }

  /// A foto vai para o servidor; um caminho do aparelho só existiria aqui e
  /// não apareceria para quem conversa com este usuário.
  Future<String> _enviarFotoPerfil(XFile photo) async {
    return enviarFotoPerfil(
      await photo.readAsBytes(),
      photo.name.isNotEmpty
          ? photo.name
          : 'perfil_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
  }

  Future<void> _abrirCadastroDocumento() async {
    final salvou = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _DocumentoSheet(),
    );
    if (salvou == true) {
      ref.invalidate(providerProfileProvider);
      try {
        final usuario = await ref.read(authRepositoryProvider).getMe();
        if (usuario != null && mounted) {
          ref.read(authProvider.notifier).updateUser(usuario);
        }
      } catch (_) {}
    }
  }

  String _formatCpfCnpj(String? digitsRaw, String? tipo) {
    final digits = (digitsRaw ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return 'Não informado';
    if (tipo == 'CNPJ' && digits.length == 14) {
      return '${digits.substring(0, 2)}.${digits.substring(2, 5)}.'
          '${digits.substring(5, 8)}/${digits.substring(8, 12)}-'
          '${digits.substring(12, 14)}';
    }
    if (digits.length == 11) {
      return '${digits.substring(0, 3)}.${digits.substring(3, 6)}.'
          '${digits.substring(6, 9)}-${digits.substring(9, 11)}';
    }
    return digits;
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
    if (user == null) return const SizedBox();
    final providerData = user.isPrestador
        ? ref.watch(providerProfileProvider).valueOrNull
        : null;
    final cpfCnpj = user.cpf ?? providerData?['cpf_cnpj']?.toString();
    final tipoDocumento = providerData?['tipo_documento']?.toString();

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(onPressed: () => context.pop()),
        title: const Column(
          children: [
            Text(
              'Editar perfil',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            Text(
              'Dados pessoais visíveis no app',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
        centerTitle: true,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // ── Avatar ────────────────────────────────────────────
                  Center(
                    child: GestureDetector(
                      onTap: _photoLoading ? null : _showPhotoPicker,
                      child: Stack(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.4),
                                width: 3,
                              ),
                            ),
                            child: AppAvatar(
                              name: user.nome,
                              imageUrl: user.fotoPerfil,
                              radius: 48,
                            ),
                          ),
                          if (_photoLoading)
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.35),
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Positioned(
                            bottom: 4,
                            right: 4,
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
                                Icons.camera_alt_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Tocar para alterar',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Text(
                    'PNG ou JPG · max 5MB',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // ── Nome completo ─────────────────────────────────────
                  _FieldLabel('NOME COMPLETO'),
                  const SizedBox(height: 8),
                  _InputField(
                    controller: _nomeCtrl,
                    hint: 'Seu nome completo',
                    icon: Icons.person_outline_rounded,
                    keyboardType: TextInputType.name,
                    textCapitalization: TextCapitalization.words,
                    voiceMaxLength: 120,
                  ),
                  const SizedBox(height: 20),

                  // ── E-mail ────────────────────────────────────────────
                  _FieldLabel('E-MAIL'),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.mail_outline_rounded,
                          size: 18,
                          color: AppColors.textTertiary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            user.email,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'O e-mail não pode ser alterado.',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Telefone ──────────────────────────────────────────
                  _FieldLabel('TELEFONE'),
                  const SizedBox(height: 8),
                  _InputField(
                    controller: _telefoneCtrl,
                    hint: '+55 (11) 00000-0000',
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 20),

                  // ── CPF/CNPJ (prestador) ───────────────────────────────
                  if (user.isPrestador || (cpfCnpj ?? '').isNotEmpty) ...[
                    _FieldLabel(tipoDocumento == 'CNPJ' ? 'CNPJ' : 'CPF'),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: (cpfCnpj == null || cpfCnpj.isEmpty)
                          ? _abrirCadastroDocumento
                          : null,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.badge_outlined,
                              size: 18,
                              color: AppColors.textTertiary,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              _formatCpfCnpj(cpfCnpj, tipoDocumento),
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              (cpfCnpj == null || cpfCnpj.isEmpty)
                                  ? Icons.add_circle_outline_rounded
                                  : Icons.lock_rounded,
                              size: (cpfCnpj == null || cpfCnpj.isEmpty)
                                  ? 18
                                  : 14,
                              color: (cpfCnpj == null || cpfCnpj.isEmpty)
                                  ? AppColors.primary
                                  : AppColors.textTertiary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      cpfCnpj == null || cpfCnpj.isEmpty
                          ? 'Toque para cadastrar seu documento.'
                          : 'Para alterar seu documento, entre em contato com o suporte.',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // ── Bottom buttons ────────────────────────────────────────────
          Container(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              MediaQuery.of(context).padding.bottom + 14,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => context.pop(),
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
                      'Cancelar',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: (_loading || !_changed) ? null : _save,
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
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Salvar alterações',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              SizedBox(width: 6),
                              Icon(Icons.check_rounded, size: 16),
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
}

class _DocumentoSheet extends StatefulWidget {
  const _DocumentoSheet();

  @override
  State<_DocumentoSheet> createState() => _DocumentoSheetState();
}

class _DocumentoSheetState extends State<_DocumentoSheet> {
  String _tipo = 'CPF';
  final _docCtrl = TextEditingController();
  String? _erro;
  bool _salvando = false;

  final _mascaraCpf = MaskTextInputFormatter(
    mask: '###.###.###-##',
    filter: {'#': RegExp(r'[0-9]')},
  );
  final _mascaraCnpj = MaskTextInputFormatter(
    mask: '##.###.###/####-##',
    filter: {'#': RegExp(r'[0-9]')},
  );

  MaskTextInputFormatter get _mascara =>
      _tipo == 'CNPJ' ? _mascaraCnpj : _mascaraCpf;

  @override
  void dispose() {
    _docCtrl.dispose();
    super.dispose();
  }

  void _selecionar(String tipo) {
    if (_tipo == tipo) return;
    setState(() {
      _tipo = tipo;
      _docCtrl.clear();
      _mascaraCpf.clear();
      _mascaraCnpj.clear();
      _erro = null;
    });
  }

  Future<void> _salvar() async {
    final digitos = _docCtrl.text.replaceAll(RegExp(r'\D'), '');
    if (_tipo == 'CNPJ') {
      setState(
        () => _erro =
            'O documento da conta Workin é o CPF. Cadastre o CPF aqui; o CNPJ pode ser usado só como chave Pix.',
      );
      return;
    }
    if (!DocumentValidators.isValid(digitos, _tipo)) {
      setState(() => _erro = 'CPF inválido');
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      // O backend grava o CPF em /users/me. /providers/me ignora cpf_cnpj.
      await ApiClient.dio.put('/users/me', data: {'cpf': digitos});
      if (mounted) Navigator.of(context).pop(true);
    } on DioException catch (e) {
      if (mounted) setState(() => _erro = _mensagemFalhaDocumento(e));
    } catch (_) {
      if (mounted) {
        setState(() => _erro = 'Não foi possível salvar. Tente novamente.');
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  String _mensagemFalhaDocumento(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return 'Sem conexão com o servidor. Verifique a internet e tente de novo.';
    }
    return ApiException.fromDio(e).message;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Cadastrar documento',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'Informe seu CPF ou CNPJ para completar sua verificação.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                _TipoDocBtn(
                  label: 'CPF',
                  selecionado: _tipo == 'CPF',
                  onTap: () => _selecionar('CPF'),
                ),
                const SizedBox(width: 16),
                _TipoDocBtn(
                  label: 'CNPJ',
                  selecionado: _tipo == 'CNPJ',
                  onTap: () => _selecionar('CNPJ'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _docCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [_mascara],
              decoration: InputDecoration(
                hintText: _tipo == 'CPF'
                    ? '000.000.000-00'
                    : '00.000.000/0000-00',
                errorText: _erro,
                prefixIcon: const Icon(
                  Icons.badge_outlined,
                  size: 18,
                  color: AppColors.textTertiary,
                ),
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
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _salvando ? null : _salvar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: _salvando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Salvar',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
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

class _TipoDocBtn extends StatelessWidget {
  final String label;
  final bool selecionado;
  final VoidCallback onTap;
  const _TipoDocBtn({
    required this.label,
    required this.selecionado,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selecionado ? AppColors.primary : AppColors.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selecionado ? AppColors.primary : AppColors.border,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selecionado ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
          letterSpacing: 0.7,
        ),
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final int? voiceMaxLength;

  const _InputField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.voiceMaxLength,
  });

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      maxLength: voiceMaxLength,
      decoration: InputDecoration(
        hintText: hint,
        counterText: '',
        hintStyle: const TextStyle(color: AppColors.textTertiary, fontSize: 14),
        prefixIcon: Icon(icon, size: 18, color: AppColors.textTertiary),
        contentPadding: EdgeInsets.fromLTRB(
          14,
          14,
          voiceMaxLength == null ? 14 : 48,
          14,
        ),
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
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
    );
    final limite = voiceMaxLength;
    if (limite == null) return field;
    return VoiceInputCorner(
      controller: controller,
      maxLength: limite,
      tooltip: 'Ditar nome',
      child: field,
    );
  }
}
