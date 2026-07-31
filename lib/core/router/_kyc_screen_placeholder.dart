import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../constants/app_colors.dart';
import '../network/api_client.dart';
import '../widgets/app_button.dart';

enum _StatusKyc {
  naoEnviado,
  pendente,
  aprovado,
  recusado;

  factory _StatusKyc.fromApi(Object? valor) {
    return switch (valor) {
      'PENDENTE' => pendente,
      'APROVADO' => aprovado,
      'RECUSADO' => recusado,
      _ => naoEnviado,
    };
  }
}

class KycPlaceholderScreen extends ConsumerStatefulWidget {
  const KycPlaceholderScreen({super.key});

  @override
  ConsumerState<KycPlaceholderScreen> createState() =>
      _KycPlaceholderScreenState();
}

class _KycPlaceholderScreenState extends ConsumerState<KycPlaceholderScreen> {
  late _StatusKyc _status;
  bool _carregandoStatus = true;
  bool _falhaAoCarregar = false;

  @override
  void initState() {
    super.initState();
    final usuario = ref.read(currentUserProvider);
    _status = usuario?.isVerificado == true
        ? _StatusKyc.aprovado
        : _StatusKyc.naoEnviado;
    _carregarStatus();
  }

  Future<void> _carregarStatus() async {
    if (mounted) {
      setState(() {
        _carregandoStatus = true;
        _falhaAoCarregar = false;
      });
    }

    try {
      final resposta = await ApiClient.dio.get<Map<String, dynamic>>(
        '/kyc/status',
      );
      final corpo = resposta.data;
      final dados = corpo?['data'] is Map<String, dynamic>
          ? corpo!['data'] as Map<String, dynamic>
          : corpo;

      if (!mounted) return;
      setState(() {
        _status = _StatusKyc.fromApi(dados?['status']);
        _carregandoStatus = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregandoStatus = false;
        _falhaAoCarregar = true;
      });
    }
  }

  void _informarEnvioIndisponivel() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'O envio seguro de documentos ainda não está disponível no app.',
        ),
        backgroundColor: AppColors.warning,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verificação de identidade'),
        leading: BackButton(onPressed: context.pop),
      ),
      body: _carregandoStatus
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _carregarStatus,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: [
                  if (_falhaAoCarregar) ...[
                    _AvisoFalha(onTentarNovamente: _carregarStatus),
                    const SizedBox(height: 16),
                  ],
                  _CartaoStatus(status: _status),
                  const SizedBox(height: 32),
                  if (_status
                      case _StatusKyc.naoEnviado || _StatusKyc.recusado) ...[
                    const _Etapa(
                      numero: 1,
                      titulo: 'Documento de identidade',
                      subtitulo: 'CNH ou RG (frente e verso)',
                      icone: Icons.badge_outlined,
                    ),
                    const SizedBox(height: 12),
                    const _Etapa(
                      numero: 2,
                      titulo: 'Selfie com documento',
                      subtitulo: 'Segure o documento próximo ao rosto',
                      icone: Icons.face_outlined,
                    ),
                    const SizedBox(height: 32),
                    AppButton(
                      label: 'Enviar para verificação',
                      onPressed: _informarEnvioIndisponivel,
                    ),
                  ] else if (_status == _StatusKyc.pendente)
                    const _MensagemCentral(
                      icone: Icons.hourglass_top_rounded,
                      cor: AppColors.warning,
                      titulo: 'Análise em andamento',
                      descricao: 'Prazo: 1–2 dias úteis',
                    )
                  else
                    const _MensagemCentral(
                      icone: Icons.verified_user_rounded,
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
        leading: const Icon(Icons.error_outline, color: AppColors.error),
        title: const Text('Não foi possível atualizar o status.'),
        trailing: IconButton(
          tooltip: 'Tentar novamente',
          onPressed: onTentarNovamente,
          icon: const Icon(Icons.refresh),
        ),
      ),
    );
  }
}

class _CartaoStatus extends StatelessWidget {
  const _CartaoStatus({required this.status});

  final _StatusKyc status;

  Color get _cor => switch (status) {
    _StatusKyc.aprovado => AppColors.success,
    _StatusKyc.pendente => AppColors.warning,
    _StatusKyc.recusado => AppColors.error,
    _StatusKyc.naoEnviado => AppColors.textSecondary,
  };

  IconData get _icone => switch (status) {
    _StatusKyc.aprovado => Icons.verified_user_rounded,
    _StatusKyc.pendente => Icons.hourglass_top_rounded,
    _StatusKyc.recusado => Icons.gpp_bad_rounded,
    _StatusKyc.naoEnviado => Icons.shield_outlined,
  };

  String get _titulo => switch (status) {
    _StatusKyc.aprovado => 'KYC aprovado',
    _StatusKyc.pendente => 'Aguardando análise',
    _StatusKyc.recusado => 'Verificação recusada',
    _StatusKyc.naoEnviado => 'Verificação necessária',
  };

  String get _descricao => switch (status) {
    _StatusKyc.aprovado => 'Sua identidade foi verificada com sucesso',
    _StatusKyc.pendente => 'Seus documentos estão em análise',
    _StatusKyc.recusado => 'Seus documentos foram recusados. Tente novamente.',
    _StatusKyc.naoEnviado =>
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
          Icon(_icone, color: _cor, size: 28),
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

  final IconData icone;
  final Color cor;
  final String titulo;
  final String descricao;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 20),
        Icon(icone, size: 64, color: cor),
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
  });

  final int numero;
  final String titulo;
  final String subtitulo;
  final IconData icone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.dark,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icone, color: AppColors.primary, size: 22),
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
                  subtitulo,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.upload_outlined, color: AppColors.primary),
        ],
      ),
    );
  }
}
