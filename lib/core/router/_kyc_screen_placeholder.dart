import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../constants/app_colors.dart';
import '../network/api_client.dart';
import '../providers/kyc_status_provider.dart';
import '../widgets/app_button.dart';
import '../../core/widgets/workin_icon.dart';

class KycPlaceholderScreen extends ConsumerStatefulWidget {
  const KycPlaceholderScreen({super.key});

  @override
  ConsumerState<KycPlaceholderScreen> createState() =>
      _KycPlaceholderScreenState();
}

class _KycPlaceholderScreenState extends ConsumerState<KycPlaceholderScreen> {
  File? _documentoImg;
  File? _selfieImg;
  bool _enviando = false;

  Future<ImageSource?> _escolherFonte({bool permitirGaleria = true}) {
    if (!permitirGaleria) return Future.value(ImageSource.camera);
    return showModalBottomSheet<ImageSource>(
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
                leading: const WorkinIcon(
                  WorkinIcons.galeria,
                  color: AppColors.primary,
                ),
                title: const Text('Escolher da galeria'),
                onTap: () => ctx.pop(ImageSource.gallery),
              ),
              ListTile(
                leading: const WorkinIcon(
                  WorkinIcons.camera,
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
  }

  Future<void> _escolherDocumento() async {
    final source = await _escolherFonte();
    if (source == null) return;
    final foto = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (foto == null || !mounted) return;
    setState(() => _documentoImg = File(foto.path));
  }

  Future<void> _tirarSelfie() async {
    final foto = await ImagePicker().pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (foto == null || !mounted) return;
    setState(() => _selfieImg = File(foto.path));
  }

  Future<String> _uploadImagem(File arquivo, String tipo) async {
    final formData = FormData.fromMap({
      'tipo': tipo,
      'file': await MultipartFile.fromFile(
        arquivo.path,
        filename: 'foto_${DateTime.now().millisecondsSinceEpoch}.jpg',
        contentType: DioMediaType('image', 'jpeg'),
      ),
    });
    final resposta = await ApiClient.dio.post<Map<String, dynamic>>(
      '/kyc/upload',
      data: formData,
    );
    final corpo = resposta.data?['data'] ?? resposta.data;
    return (corpo as Map)['path'] as String;
  }

  Future<void> _enviarVerificacao() async {
    final documento = _documentoImg;
    final selfie = _selfieImg;
    if (documento == null || selfie == null) return;

    setState(() => _enviando = true);
    try {
      final documentoUrl = await _uploadImagem(documento, 'documento');
      final selfieUrl = await _uploadImagem(selfie, 'selfie');
      await ApiClient.dio.post(
        '/kyc/submit',
        data: {'documento_url': documentoUrl, 'selfie_url': selfieUrl},
      );
      if (!mounted) return;
      setState(() {
        _documentoImg = null;
        _selfieImg = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Documentos enviados! Você será avisado do resultado.'),
          backgroundColor: AppColors.success,
        ),
      );
      ref.invalidate(kycStatusProvider);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível enviar seus documentos. Tente novamente.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusAsync = ref.watch(kycStatusProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verificação de identidade'),
        leading: BackButton(onPressed: context.pop),
      ),
      body: statusAsync.isLoading && !statusAsync.hasValue
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => ref.refresh(kycStatusProvider.future),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: [
                  if (statusAsync.hasError) ...[
                    _AvisoFalha(
                      onTentarNovamente: () =>
                          ref.refresh(kycStatusProvider.future),
                    ),
                    const SizedBox(height: 16),
                  ],
                  _CartaoStatus(
                    status: statusAsync.valueOrNull ?? KycStatus.naoEnviado,
                  ),
                  const SizedBox(height: 32),
                  if (statusAsync.valueOrNull
                      case KycStatus.naoEnviado || KycStatus.recusado) ...[
                    _Etapa(
                      numero: 1,
                      titulo: 'Documento de identidade',
                      subtitulo: 'CNH ou RG (frente e verso)',
                      icone: WorkinIcons.documentoVerificado,
                      imagem: _documentoImg,
                      onTap: _enviando ? null : _escolherDocumento,
                    ),
                    const SizedBox(height: 12),
                    _Etapa(
                      numero: 2,
                      titulo: 'Selfie com documento',
                      subtitulo: 'Segure o documento próximo ao rosto',
                      icone: WorkinIcons.usuario,
                      imagem: _selfieImg,
                      onTap: _enviando ? null : _tirarSelfie,
                    ),
                    const SizedBox(height: 32),
                    AppButton(
                      label: 'Enviar para verificação',
                      isLoading: _enviando,
                      onPressed: _documentoImg != null && _selfieImg != null
                          ? _enviarVerificacao
                          : null,
                    ),
                  ] else if (statusAsync.valueOrNull == KycStatus.pendente)
                    const _MensagemCentral(
                      icone: WorkinIcons.ampulheta,
                      cor: AppColors.warning,
                      titulo: 'Análise em andamento',
                      descricao: 'Prazo: 1–2 dias úteis',
                    )
                  else if (statusAsync.valueOrNull == KycStatus.aprovado)
                    const _MensagemCentral(
                      icone: WorkinIcons.escudo,
                      cor: AppColors.success,
                      titulo: 'Identidade verificada!',
                      descricao:
                          'Você pode enviar propostas e receber pagamentos',
                    ),
                ],
              ),
            ),
    );
  }
}

class _AvisoFalha extends StatelessWidget {
  const _AvisoFalha({required this.onTentarNovamente});

  final Future<void> Function() onTentarNovamente;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.error.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
      child: ListTile(
        leading: const WorkinIcon(WorkinIcons.erro, color: AppColors.error),
        title: const Text('Não foi possível atualizar o status.'),
        trailing: IconButton(
          tooltip: 'Tentar novamente',
          onPressed: onTentarNovamente,
          icon: const WorkinIcon(WorkinIcons.atualizar),
        ),
      ),
    );
  }
}

class _CartaoStatus extends StatelessWidget {
  const _CartaoStatus({required this.status});

  final KycStatus status;

  Color get _cor => switch (status) {
    KycStatus.aprovado => AppColors.success,
    KycStatus.pendente => AppColors.warning,
    KycStatus.recusado => AppColors.error,
    KycStatus.naoEnviado => AppColors.textSecondary,
  };

  WorkinIcons get _icone => switch (status) {
    KycStatus.aprovado => WorkinIcons.escudo,
    KycStatus.pendente => WorkinIcons.ampulheta,
    KycStatus.recusado => WorkinIcons.escudoAlerta,
    KycStatus.naoEnviado => WorkinIcons.escudo,
  };

  String get _titulo => switch (status) {
    KycStatus.aprovado => 'KYC aprovado',
    KycStatus.pendente => 'Aguardando análise',
    KycStatus.recusado => 'Verificação recusada',
    KycStatus.naoEnviado => 'Verificação necessária',
  };

  String get _descricao => switch (status) {
    KycStatus.aprovado => 'Sua identidade foi verificada com sucesso',
    KycStatus.pendente => 'Seus documentos estão em análise',
    KycStatus.recusado => 'Seus documentos foram recusados. Tente novamente.',
    KycStatus.naoEnviado =>
      'Envie seus documentos para começar a receber serviços',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _cor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          WorkinIcon(_icone, color: _cor, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _titulo,
                  style: TextStyle(fontWeight: FontWeight.w700, color: _cor),
                ),
                Text(
                  _descricao,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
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

class _MensagemCentral extends StatelessWidget {
  const _MensagemCentral({
    required this.icone,
    required this.cor,
    required this.titulo,
    required this.descricao,
  });

  final WorkinIcons icone;
  final Color cor;
  final String titulo;
  final String descricao;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 20),
        WorkinIcon(icone, size: 64, color: cor),
        const SizedBox(height: 12),
        Text(
          titulo,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          descricao,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _Etapa extends StatelessWidget {
  const _Etapa({
    required this.numero,
    required this.titulo,
    required this.subtitulo,
    required this.icone,
    this.imagem,
    this.onTap,
  });

  final int numero;
  final String titulo;
  final String subtitulo;
  final WorkinIcons icone;
  final File? imagem;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final selecionada = imagem != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selecionada ? AppColors.success : AppColors.border,
            width: selecionada ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: selecionada
                  ? Image.file(
                      imagem!,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      width: 44,
                      height: 44,
                      color: AppColors.dark,
                      child: WorkinIcon(
                        icone,
                        color: AppColors.primary,
                        maskColor: AppColors.dark,
                        size: 22,
                      ),
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Passo $numero: $titulo',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    selecionada
                        ? 'Foto selecionada · toque para trocar'
                        : subtitulo,
                    style: TextStyle(
                      fontSize: 12,
                      color: selecionada
                          ? AppColors.success
                          : AppColors.textSecondary,
                      fontWeight: selecionada
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            WorkinIcon(
              selecionada ? WorkinIcons.check : WorkinIcons.upload,
              color: selecionada ? AppColors.success : AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}
