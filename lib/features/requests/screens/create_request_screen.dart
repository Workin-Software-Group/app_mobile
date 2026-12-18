import 'dart:io';

import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/kyc_status_provider.dart';
import '../../../core/utils/kyc_guard.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/navegacao.dart';
import '../../../core/widgets/voice_input_button.dart';
import '../../discovery/services/search_ia_service.dart';
import '../../schedule/providers/schedule_provider.dart';
import 'requests_list_screen.dart';
import '../services/request_response_parser.dart';
import '../../../core/utils/categoria_icone.dart';
import '../../../core/utils/texto.dart';
import '../../../core/widgets/workin_icon.dart';

final categoriesProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final res = await ApiClient.dio.get('/categories');
  return parseRequestList(res.data, 'categories');
});

final addressesProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final res = await ApiClient.dio.get('/addresses');
  return parseRequestList(res.data, 'addresses');
});

class CreateRequestScreen extends ConsumerStatefulWidget {
  final String? prestadorId;
  final String? prestadorNome;
  final String? servicoTitulo;
  final List<String> categoriasNomes;
  final DateTime? dataAtendimento;
  final String? horaAtendimento;

  const CreateRequestScreen({
    super.key,
    this.categoriasNomes = const [],
    this.prestadorId,
    this.prestadorNome,
    this.servicoTitulo,
    this.dataAtendimento,
    this.horaAtendimento,
  });

  @override
  ConsumerState<CreateRequestScreen> createState() =>
      _CreateRequestScreenState();
}

class _CreateRequestScreenState extends ConsumerState<CreateRequestScreen> {
  static final _bordaData = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );
  static final _estiloDataVazio = OutlinedButton.styleFrom(
    alignment: Alignment.centerLeft,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    side: const BorderSide(color: AppColors.border),
    foregroundColor: AppColors.textSecondary,
    textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    shape: _bordaData,
  );
  static final _estiloDataPreenchido = OutlinedButton.styleFrom(
    alignment: Alignment.centerLeft,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    side: const BorderSide(color: AppColors.border),
    foregroundColor: AppColors.textPrimary,
    textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    shape: _bordaData,
  );
  final _formKey = GlobalKey<FormState>();
  final _tituloCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _searchIAService = const SearchIAService();
  String? _categoriaId;
  String? _enderecoId;
  String _urgencia = 'MEDIA';
  bool _isLoading = false;
  int _descLen = 0;
  DateTime? _dataAtendimento;
  TimeOfDay? _horaAtendimento;
  static const _maxFotos = 5;
  final List<XFile> _fotos = [];

  @override
  void initState() {
    super.initState();
    _dataAtendimento = widget.dataAtendimento;
    final hora = RegExp(
      r'^([01]\d|2[0-3]):([0-5]\d)$',
    ).firstMatch(widget.horaAtendimento ?? '');
    if (hora != null && _dataAtendimento != null) {
      _horaAtendimento = TimeOfDay(
        hour: int.parse(hora[1]!),
        minute: int.parse(hora[2]!),
      );
    }
    final tituloInicial = widget.servicoTitulo?.trim();
    if (tituloInicial != null && tituloInicial.isNotEmpty) {
      _tituloCtrl.text = tituloInicial;
    }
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
    if (_isLoading) return;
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
      final prestadorId = widget.prestadorId?.trim();
      final dataAtendimento = _dataAtendimento;
      final horaAtendimento = _horaAtendimento;
      final periodo = {
        if (dataAtendimento != null)
          'data_atendimento': dataAtendimento
              .toIso8601String()
              .split('T')
              .first,
        if (horaAtendimento != null)
          'hora_atendimento':
              '${horaAtendimento.hour.toString().padLeft(2, '0')}:${horaAtendimento.minute.toString().padLeft(2, '0')}',
      };
      if (periodo.isNotEmpty) {
        await ApiClient.dio.get(
          '/schedule/client/request-check',
          queryParameters: periodo,
        );
      }
      final fotos = await _enviarFotos();
      await ApiClient.dio.post(
        '/requests',
        data: {
          'titulo': _tituloCtrl.text.trim(),
          'descricao': _descCtrl.text.trim(),
          'categoria_id': _categoriaId,
          'endereco_id': _enderecoId,
          'urgencia': _urgencia,
          ...periodo,
          if (prestadorId != null && prestadorId.isNotEmpty)
            'prestador_id': prestadorId,
          if (fotos.isNotEmpty) 'fotos': fotos,
        },
      );
      if (mounted) {
        ref.invalidate(clientRequestsProvider);
        ref.invalidate(clientRequestedEventsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Solicitacao criada com sucesso')),
        );
        if (widget.dataAtendimento != null && context.canPop()) {
          context.pop(dataAtendimento);
        } else {
          context.go('/client/requests');
        }
      }
    } on DioException catch (e) {
      if (isKycRequiredError(ApiException.fromDio(e))) {
        if (mounted) await showKycRequiredDialog(context);
      } else if (mounted) {
        _showSnack(_submitErrorMessage(e), isError: true);
      }
    } catch (_) {
      if (mounted) {
        _showSnack(
          'Nao foi possivel publicar a solicitacao. Tente novamente.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _escolherDataAtendimento() async {
    final hoje = DateUtils.dateOnly(DateTime.now());
    final atual = _dataAtendimento;
    final limite = DateTime(hoje.year + 2, hoje.month, hoje.day);
    final data = await showDatePicker(
      context: context,
      initialDate: atual == null || atual.isBefore(hoje) ? hoje : atual,
      firstDate: hoje,
      lastDate: atual != null && atual.isAfter(limite) ? atual : limite,
      helpText: 'Data do atendimento',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (mounted && data != null) setState(() => _dataAtendimento = data);
  }

  Future<void> _escolherHoraAtendimento() async {
    final hora = await showTimePicker(
      context: context,
      initialTime: _horaAtendimento ?? const TimeOfDay(hour: 9, minute: 0),
      helpText: 'Horário de Brasília',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (mounted && hora != null) setState(() => _horaAtendimento = hora);
  }

  Widget _periodoAtendimento() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const _FieldLabel('QUANDO PRECISA DO SERVIÇO?'),
      const SizedBox(height: 4),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _isLoading ? null : _escolherDataAtendimento,
              icon: const WorkinIcon(WorkinIcons.agenda, size: 22),
              label: Text(
                _dataAtendimento == null
                    ? 'Escolher data (opcional)'
                    : AppFormatters.date(_dataAtendimento!),
              ),
              style: _dataAtendimento == null
                  ? _estiloDataVazio
                  : _estiloDataPreenchido,
            ),
          ),
          if (widget.dataAtendimento == null && _dataAtendimento != null)
            IconButton(
              tooltip: 'Remover data',
              onPressed: _isLoading
                  ? null
                  : () => setState(() {
                      _dataAtendimento = null;
                      _horaAtendimento = null;
                    }),
              icon: const WorkinIcon(WorkinIcons.fechar, size: 18),
            ),
        ],
      ),
      if (_dataAtendimento != null)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const WorkinIcon(WorkinIcons.relogio),
          title: Text(
            _horaAtendimento == null
                ? 'Escolher horário (opcional)'
                : MaterialLocalizations.of(context).formatTimeOfDay(
                    _horaAtendimento!,
                    alwaysUse24HourFormat: true,
                  ),
          ),
          subtitle: const Text('Horário de Brasília'),
          onTap: _isLoading ? null : _escolherHoraAtendimento,
          trailing: _horaAtendimento == null
              ? null
              : IconButton(
                  tooltip: 'Remover horário',
                  onPressed: _isLoading
                      ? null
                      : () => setState(() => _horaAtendimento = null),
                  icon: const WorkinIcon(WorkinIcons.fechar),
                ),
        ),
    ],
  );

  Future<void> _escolherFoto() async {
    final origem = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tirar foto'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Escolher da galeria'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (origem == null) return;
    try {
      final picker = ImagePicker();
      final restantes = _maxFotos - _fotos.length;
      final List<XFile> novas;
      if (origem == ImageSource.camera) {
        final foto = await picker.pickImage(
          source: origem,
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 82,
        );
        novas = foto == null ? const [] : [foto];
      } else {
        novas = await picker.pickMultiImage(
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 82,
        );
      }
      // O que passar do limite é descartado.
      if (mounted) setState(() => _fotos.addAll(novas.take(restantes)));
    } catch (_) {
      if (mounted) {
        _showSnack('Nao foi possivel acessar a foto.', isError: true);
      }
    }
  }

  /// Envia as fotos escolhidas e devolve os caminhos a gravar.
  Future<List<String>> _enviarFotos() async {
    final paths = <String>[];
    for (final foto in _fotos) {
      final res = await ApiClient.dio.post(
        '/requests/upload',
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes(
            await foto.readAsBytes(),
            filename: foto.name.isNotEmpty ? foto.name : 'solicitacao.jpg',
          ),
        }),
      );
      final corpo = res.data;
      final dados = corpo is Map ? corpo['data'] ?? corpo : null;
      final path = dados is Map ? dados['path']?.toString() : null;
      if (path == null || path.isEmpty) {
        throw const FormatException('Upload sem caminho.');
      }
      paths.add(path);
    }
    return paths;
  }

  String _submitErrorMessage(DioException e) {
    final status = e.response?.statusCode;
    if (status == 404 &&
        e.requestOptions.path == '/schedule/client/request-check') {
      return 'O servidor ainda precisa ser atualizado para publicar solicitações com data.';
    }
    if (status == 400) return ApiException.fromDio(e).message;
    if (status == 401) return 'Sua sessao expirou. Faca login novamente.';
    if (status == 403) return 'Apenas clientes podem criar solicitacoes.';
    if (status == 404) return ApiException.fromDio(e).message;
    if (status != null && status >= 500) {
      return 'Nao foi possivel publicar agora. Tente novamente em instantes.';
    }
    return ApiException.fromDio(e).message;
  }

  Future<void> _escolherCategoria(List<Map<String, dynamic>> cats) async {
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) =>
          _ListaCategoriasSheet(categorias: cats, selecionadaId: _categoriaId),
    );
    if (!mounted || id == null) return;
    setState(() => _categoriaId = id);
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.error : null,
      ),
    );
  }

  Future<void> _openAiAssistant(List<Map<String, dynamic>> categories) async {
    final draft = await showModalBottomSheet<_AiRequestDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AiRequestSheet(
        categories: categories,
        buildDraft: _buildAiDraft,
        generateDraft: _generateAiDraft,
      ),
    );

    if (draft == null || !mounted) return;
    setState(() {
      _tituloCtrl.text = draft.title;
      _descCtrl.text = draft.description;
      _urgencia = draft.urgency;
      if (draft.categoryId != null) _categoriaId = draft.categoryId;
    });
    _showSnack(
      draft.isLocalFallback
          ? 'Rascunho local aplicado (IA indisponivel)'
          : 'Rascunho preenchido com IA',
    );
  }

  _AiRequestDraft _buildAiDraft(
    String prompt,
    List<Map<String, dynamic>> categories,
  ) {
    final cleanPrompt = prompt.trim().replaceAll(RegExp(r'\s+'), ' ');
    final title = _suggestTitle(cleanPrompt);
    final description = _suggestDescription(cleanPrompt);

    return _AiRequestDraft(
      title: title,
      description: description,
      urgency: _suggestUrgency(cleanPrompt),
      categoryId: _suggestCategoryId(cleanPrompt, categories),
      isLocalFallback: true,
    );
  }

  Future<_AiRequestDraft> _generateAiDraft(
    String prompt,
    List<Map<String, dynamic>> categories,
  ) async {
    final result = await _searchIAService.generateRequestDraft(
      message: prompt,
      categories: categories
          .map((category) => category['nome']?.toString() ?? '')
          .where((name) => name.trim().isNotEmpty)
          .toList(),
    );
    return _AiRequestDraft(
      title: result.title.trim().isNotEmpty
          ? result.title.trim()
          : _suggestTitle(prompt),
      description: result.description.trim().isNotEmpty
          ? result.description.trim()
          : _suggestDescription(prompt),
      urgency: _normalizeUrgency(result.urgency),
      categoryId:
          _categoryIdFromHint(result.categoryHint, categories) ??
          _suggestCategoryId(prompt, categories),
      isLocalFallback: false,
    );
  }

  String _suggestTitle(String prompt) {
    final firstPart = prompt
        .split(RegExp(r'[.!?;]'))
        .first
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ');
    final raw = firstPart.isEmpty ? prompt : firstPart;
    final words = raw.split(' ').where((w) => w.trim().isNotEmpty).take(7);
    final title = words.join(' ');
    if (title.isEmpty) return 'Solicitacao de servico';
    return title[0].toUpperCase() + title.substring(1);
  }

  String _suggestDescription(String prompt) {
    final normalized = prompt.trim();
    if (normalized.length >= 80) return normalized;
    return '$normalized. Favor avaliar o local, informar materiais necessarios e combinar o melhor horario para execucao.';
  }

  String _suggestUrgency(String prompt) {
    final text = _normalize(prompt);
    if (_hasAny(text, const [
      'urgente',
      'emergencia',
      'hoje',
      'agora',
      'vazamento',
      'sem energia',
      'curto circuito',
      'entupido',
    ])) {
      return 'ALTA';
    }
    if (_hasAny(text, const [
      'sem pressa',
      'quando puder',
      'proxima semana',
      'na semana',
      'orcamento',
    ])) {
      return 'BAIXA';
    }
    return 'MEDIA';
  }

  String _normalizeUrgency(String value) {
    final normalized = value.trim().toUpperCase();
    if (normalized == 'BAIXA' ||
        normalized == 'MEDIA' ||
        normalized == 'ALTA') {
      return normalized;
    }
    return 'MEDIA';
  }

  String? _categoryIdFromHint(
    String? hint,
    List<Map<String, dynamic>> categories,
  ) {
    final normalizedHint = _normalize(hint ?? '');
    if (normalizedHint.isEmpty) return null;

    for (final category in categories) {
      final id = category['id'] as String?;
      final name = _normalize(category['nome']?.toString() ?? '');
      if (id != null &&
          name.isNotEmpty &&
          (normalizedHint.contains(name) || name.contains(normalizedHint))) {
        return id;
      }
    }
    return null;
  }

  String? _suggestCategoryId(
    String prompt,
    List<Map<String, dynamic>> categories,
  ) {
    if (categories.isEmpty) return null;

    final text = _normalize(prompt);
    final matches = <String, List<String>>{
      'eletri': [
        'chuveiro',
        'tomada',
        'lampada',
        'energia',
        'disjuntor',
        'fio',
      ],
      'encana': ['vazamento', 'cano', 'torneira', 'pia', 'ralo', 'descarga'],
      'limpez': ['limpeza', 'faxina', 'limpar', 'pos obra'],
      'pintur': ['pintura', 'pintar', 'tinta', 'parede'],
      'reform': ['reforma', 'quebrar', 'conserto', 'reparo', 'instalar'],
      'jardin': ['jardim', 'grama', 'poda', 'planta'],
      'marce': ['madeira', 'armario', 'porta', 'movel', 'prateleira'],
    };

    var bestScore = 0;
    String? bestId;
    for (final category in categories) {
      final id = category['id'] as String?;
      final name = _normalize(category['nome']?.toString() ?? '');
      var score = text.contains(name) && name.isNotEmpty ? 4 : 0;
      for (final entry in matches.entries) {
        if (!name.contains(entry.key)) continue;
        score += entry.value.where(text.contains).length * 2;
      }
      if (score > bestScore && id != null) {
        bestScore = score;
        bestId = id;
      }
    }
    return bestId;
  }

  bool _hasAny(String text, List<String> terms) => terms.any(text.contains);

  String _normalize(String value) {
    return value.toLowerCase().replaceAllMapped(
      RegExp(r'[áàâãäéèêëíìîïóòôõöúùûüç]'),
      (m) => const {
        'á': 'a',
        'à': 'a',
        'â': 'a',
        'ã': 'a',
        'ä': 'a',
        'é': 'e',
        'è': 'e',
        'ê': 'e',
        'ë': 'e',
        'í': 'i',
        'ì': 'i',
        'î': 'i',
        'ï': 'i',
        'ó': 'o',
        'ò': 'o',
        'ô': 'o',
        'õ': 'o',
        'ö': 'o',
        'ú': 'u',
        'ù': 'u',
        'û': 'u',
        'ü': 'u',
        'ç': 'c',
      }[m.group(0)]!,
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final addressesAsync = ref.watch(addressesProvider);
    final categories =
        categoriesAsync.asData?.value ?? const <Map<String, dynamic>>[];
    final kycAprovado =
        ref.watch(kycStatusProvider).valueOrNull == KycStatus.aprovado;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(onPressed: _goBack, color: AppColors.textPrimary),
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
            icon: const WorkinIcon(
              WorkinIcons.fechar,
              color: AppColors.textPrimary,
            ),
            onPressed: () => context.go('/client'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 104),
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
            const SizedBox(height: 16),
            if (widget.prestadorNome != null &&
                widget.prestadorNome!.trim().isNotEmpty) ...[
              _PrestadorSelecionadoCard(
                key: ValueKey(widget.prestadorId ?? widget.prestadorNome),
                nome: widget.prestadorNome!.trim(),
              ),
              const SizedBox(height: 16),
            ],
            if (!kycAprovado) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.warningLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const WorkinIcon(
                      WorkinIcons.escudo,
                      color: AppColors.warning,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Verifique sua identidade (KYC) para poder publicar solicitações.',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.push('/onboarding/kyc'),
                      child: const Text(
                        'Verificar',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            _periodoAtendimento(),
            const SizedBox(height: 16),

            // ── TÍTULO ────────────────────────────────────
            const _FieldLabel('TÍTULO'),
            const SizedBox(height: 6),
            VoiceInputCorner(
              controller: _tituloCtrl,
              maxLength: 120,
              tooltip: 'Ditar título',
              child: TextFormField(
                controller: _tituloCtrl,
                textInputAction: TextInputAction.next,
                maxLength: 120,
                style: const TextStyle(fontSize: 15),
                decoration: _inputDecoration('Instalar chuveiro elétrico')
                    .copyWith(
                      counterText: '',
                      contentPadding: const EdgeInsets.fromLTRB(16, 14, 48, 14),
                    ),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Informe o título' : null,
              ),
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
              data: (todas) {
                // Prestador escolhido: só as categorias dele (se bater com o catálogo).
                final chaves = widget.categoriasNomes
                    .map((n) => semAcento(n.toLowerCase()))
                    .toSet();
                final doPrestador = todas
                    .where(
                      (c) => chaves.contains(
                        semAcento((c['nome'] as String? ?? '').toLowerCase()),
                      ),
                    )
                    .toList();
                final cats = doPrestador.isEmpty ? todas : doPrestador;
                final podeTrocar = cats.length > 1;
                if (_categoriaId == null && doPrestador.isNotEmpty) {
                  _categoriaId = cats.first['id']?.toString();
                }
                Map<String, dynamic>? selecionada;
                for (final c in cats) {
                  if (c['id']?.toString() == _categoriaId) {
                    selecionada = c;
                    break;
                  }
                }
                final nome = selecionada?['nome'] as String? ?? '';
                return Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: podeTrocar ? () => _escolherCategoria(cats) : null,
                    child: Ink(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border, width: 1.5),
                      ),
                      child: Row(
                        children: [
                          WorkinIcon(
                            nome.isEmpty
                                ? WorkinIcons.categoria
                                : iconeDaCategoria(nome),
                            size: 20,
                            color: nome.isEmpty
                                ? AppColors.textTertiary
                                : AppColors.textPrimary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              nome.isEmpty ? 'Escolher categoria' : nome,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: nome.isEmpty
                                    ? FontWeight.w400
                                    : FontWeight.w600,
                                color: nome.isEmpty
                                    ? AppColors.textTertiary
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (podeTrocar)
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: AppColors.textSecondary,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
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
            VoiceInputCorner(
              controller: _descCtrl,
              maxLength: 500,
              child: TextFormField(
                controller: _descCtrl,
                maxLines: 5,
                maxLength: 500,
                style: const TextStyle(fontSize: 14, height: 1.5),
                decoration:
                    _inputDecoration(
                      'Descreva com detalhes o que precisa ser feito, materiais necessários, etc.',
                    ).copyWith(
                      counterText: '',
                      contentPadding: const EdgeInsets.fromLTRB(16, 14, 48, 14),
                    ),
                validator: (v) => (v == null || v.length < 10)
                    ? 'Mínimo 10 caracteres'
                    : null,
              ),
            ),
            const SizedBox(height: 20),

            // ── FOTO (opcional) ───────────────────────────
            _FieldLabel('FOTOS DO SERVIÇO (OPCIONAL · ATÉ $_maxFotos)'),
            const SizedBox(height: 8),
            SizedBox(
              height: 96,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final (i, foto) in _fotos.indexed)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              File(foto.path),
                              width: 96,
                              height: 96,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 2,
                            right: 2,
                            child: InkWell(
                              onTap: _isLoading
                                  ? null
                                  : () => setState(() => _fotos.removeAt(i)),
                              child: const CircleAvatar(
                                radius: 11,
                                backgroundColor: Colors.black54,
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_fotos.length < _maxFotos)
                    InkWell(
                      onTap: _isLoading ? null : _escolherFoto,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_a_photo_outlined),
                            SizedBox(height: 4),
                            Text('Adicionar', style: TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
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
                      final sel = _enderecoId == a['id']?.toString();
                      // A API pode retornar o logradouro como `rua` ou
                      // `logradouro`; o apelido é o nome informado no cadastro.
                      final apelido = (a['apelido'] ?? a['label'])
                          ?.toString()
                          .trim();
                      final logradouro = a['logradouro'] ?? a['rua'];
                      final label = apelido != null && apelido.isNotEmpty
                          ? apelido
                          : logradouro != null
                          ? '$logradouro, ${a['numero'] ?? ''}'
                          : 'Endereço';
                      final sub = a['bairro'] != null
                          ? '${a['bairro']} · ${a['cidade']}'
                          : '';
                      return GestureDetector(
                        onTap: () => setState(() {
                          _enderecoId = a['id']?.toString();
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
                                child: WorkinIcon(
                                  WorkinIcons.localizacao,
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
                              WorkinIcon(
                                WorkinIcons.chevronDireita,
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
                    onPressed: _goBack,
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
      // Sobe o botão acima da barra flutuante do shell (64px + margem).
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: FloatingActionButton.extended(
          onPressed: () => _openAiAssistant(categories),
          backgroundColor: AppColors.dark,
          foregroundColor: AppColors.primary,
          elevation: 3,
          icon: const WorkinIcon(WorkinIcons.ia),
          label: const Text(
            'IA',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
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

  void _goBack() {
    voltar(context, fallback: '/client/requests');
  }
}

class _PrestadorSelecionadoCard extends StatelessWidget {
  final String nome;

  const _PrestadorSelecionadoCard({super.key, required this.nome});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const WorkinIcon(WorkinIcons.usuario, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Prestador selecionado',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  nome,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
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

class _AiRequestDraft {
  final String title;
  final String description;
  final String urgency;
  final String? categoryId;
  final bool isLocalFallback;

  const _AiRequestDraft({
    required this.title,
    required this.description,
    required this.urgency,
    required this.categoryId,
    this.isLocalFallback = false,
  });
}

class _AiRequestSheet extends StatefulWidget {
  final List<Map<String, dynamic>> categories;
  final _AiRequestDraft Function(String, List<Map<String, dynamic>>) buildDraft;
  final Future<_AiRequestDraft> Function(String, List<Map<String, dynamic>>)
  generateDraft;

  const _AiRequestSheet({
    required this.categories,
    required this.buildDraft,
    required this.generateDraft,
  });

  @override
  State<_AiRequestSheet> createState() => _AiRequestSheetState();
}

class _AiRequestSheetState extends State<_AiRequestSheet> {
  final _promptCtrl = TextEditingController();
  _AiRequestDraft? _draft;
  bool _isGenerating = false;
  bool _dictating = false;
  String? _error;

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final prompt = _promptCtrl.text.trim();
    if (_isGenerating || prompt.length < 8) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isGenerating = true;
      _error = null;
    });

    try {
      final draft = await widget.generateDraft(prompt, widget.categories);
      if (!mounted) return;
      setState(() {
        _draft = draft;
        _isGenerating = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isGenerating = false;
        _error = _mensagemDeFalha(error);
      });
    }
  }

  String _mensagemDeFalha(Object error) {
    if (error is DioException) {
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout) {
        return 'Não foi possível conectar à IA. Confira a conexão e tente novamente.';
      }
      return ApiException.fromDio(error).message;
    }
    return 'Não foi possível consultar a IA agora. Tente novamente.';
  }

  void _usarRascunhoLocal() {
    final prompt = _promptCtrl.text.trim();
    if (prompt.length < 8) return;
    setState(() {
      _error = null;
      _draft = widget.buildDraft(prompt, widget.categories);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final canGenerate = !_isGenerating && _promptCtrl.text.trim().length >= 8;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Row(
                  children: [
                    _AiSheetAvatar(),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Preencher com IA',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Fale ou escreva o serviço e envie para a IA.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_isGenerating)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: _AiStatusLine(
                      text: 'Consultando a IA e montando o rascunho...',
                      loading: true,
                    ),
                  ),
                if (_error != null) ...[
                  _LoadInlineError(message: _error!, onRetry: _generate),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _usarRascunhoLocal,
                      child: const Text('Preencher sem IA'),
                    ),
                  ),
                ],
                if (_draft != null) ...[
                  _AiDraftPreview(draft: _draft!),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(_draft),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Usar rascunho'),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: _dictating
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _promptCtrl,
                                enabled: !_isGenerating,
                                minLines: 1,
                                maxLines: 5,
                                maxLength: 420,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  hintText: _dictating
                                      ? 'Pode falar...'
                                      : 'Descreva o serviço...',
                                  hintStyle: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textTertiary,
                                  ),
                                  counterText: '',
                                  isDense: true,
                                  filled: false,
                                  fillColor: Colors.transparent,
                                  contentPadding: const EdgeInsets.fromLTRB(
                                    16,
                                    12,
                                    8,
                                    12,
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  disabledBorder: InputBorder.none,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: VoiceInputButton(
                                controller: _promptCtrl,
                                maxLength: 420,
                                tooltip: 'Ditar pedido',
                                onText: (_) => setState(() {}),
                                onListeningChanged: (listening) {
                                  if (mounted) {
                                    setState(() => _dictating = listening);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _SendIaButton(
                      enabled: canGenerate,
                      loading: _isGenerating,
                      onPressed: _generate,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AiSheetAvatar extends StatelessWidget {
  const _AiSheetAvatar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const WorkinIcon(
        WorkinIcons.ia,
        color: AppColors.primary,
        size: 20,
      ),
    );
  }
}

class _AiStatusLine extends StatelessWidget {
  final String text;
  final bool loading;

  const _AiStatusLine({required this.text, this.loading = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (loading) ...[
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _SendIaButton extends StatelessWidget {
  final bool enabled;
  final bool loading;
  final VoidCallback onPressed;

  const _SendIaButton({
    required this.enabled,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final active = enabled || loading;
    return Tooltip(
      message: 'Enviar para a IA',
      child: Material(
        color: active ? AppColors.primary : AppColors.border,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: loading || !enabled ? null : onPressed,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : WorkinIcon(
                      WorkinIcons.enviar,
                      color: active ? Colors.white : AppColors.textTertiary,
                      size: 22,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AiDraftPreview extends StatelessWidget {
  final _AiRequestDraft draft;

  const _AiDraftPreview({required this.draft});

  @override
  Widget build(BuildContext context) {
    final isLocal = draft.isLocalFallback;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isLocal
            ? AppColors.warningLight
            : AppColors.primaryLight.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLocal
              ? AppColors.warning.withValues(alpha: 0.35)
              : AppColors.primary.withValues(alpha: 0.22),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              WorkinIcon(
                isLocal ? WorkinIcons.anotacao : WorkinIcons.ia,
                size: 16,
                color: isLocal ? AppColors.warning : AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                isLocal ? 'Rascunho local' : 'Gerado pela IA',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isLocal ? AppColors.warning : AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            draft.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            draft.description,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              height: 1.35,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Urgencia: ${draft.urgency}',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ListaCategoriasSheet extends StatefulWidget {
  final List<Map<String, dynamic>> categorias;
  final String? selecionadaId;

  const _ListaCategoriasSheet({
    required this.categorias,
    required this.selecionadaId,
  });

  @override
  State<_ListaCategoriasSheet> createState() => _ListaCategoriasSheetState();
}

class _ListaCategoriasSheetState extends State<_ListaCategoriasSheet> {
  final _busca = TextEditingController();
  final _filtro = ValueNotifier('');

  @override
  void dispose() {
    _busca.dispose();
    _filtro.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _filtrar(String termo) {
    final q = semAcento(termo.trim().toLowerCase());
    if (q.isEmpty) return widget.categorias;
    return [
      for (final c in widget.categorias)
        if (semAcento((c['nome'] as String? ?? '').toLowerCase()).contains(q))
          c,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final altura = MediaQuery.sizeOf(context).height * 0.72;
    final inferior = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: altura,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Categoria',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: TextField(
                controller: _busca,
                onChanged: (v) => _filtro.value = v,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Buscar categoria',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.background,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ValueListenableBuilder<String>(
                valueListenable: _filtro,
                builder: (context, termo, _) {
                  final visiveis = _filtrar(termo);
                  if (visiveis.isEmpty) {
                    return const Center(
                      child: Text(
                        'Nenhuma categoria encontrada',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: EdgeInsets.fromLTRB(8, 0, 8, inferior + 12),
                    itemCount: visiveis.length,
                    itemBuilder: (context, i) {
                      final c = visiveis[i];
                      final id = c['id']?.toString();
                      final nome = c['nome'] as String? ?? '';
                      final sel = id != null && id == widget.selecionadaId;
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        leading: WorkinIcon(
                          iconeDaCategoria(nome),
                          size: 22,
                          color: sel
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                        title: Text(
                          nome,
                          style: TextStyle(
                            fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        trailing: sel
                            ? const Icon(Icons.check, color: AppColors.primary)
                            : null,
                        onTap: id == null
                            ? null
                            : () => Navigator.pop(context, id),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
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
          const WorkinIcon(WorkinIcons.erro, size: 18, color: AppColors.error),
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
            const WorkinIcon(
              WorkinIcons.adicionarLocal,
              color: AppColors.primary,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Adicionar endereço',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
