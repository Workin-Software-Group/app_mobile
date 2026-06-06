import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_colors.dart';
import '../network/api_client.dart';
import '../widgets/app_button.dart';
import '../../features/auth/providers/auth_provider.dart';

class KycPlaceholderScreen extends ConsumerStatefulWidget {
  const KycPlaceholderScreen({super.key});

  @override
  ConsumerState<KycPlaceholderScreen> createState() => _KycPlaceholderScreenState();
}

class _KycPlaceholderScreenState extends ConsumerState<KycPlaceholderScreen> {
  String _kycStatus = 'NAO_ENVIADO';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    if (user?.isVerificado == true) _kycStatus = 'APROVADO';
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    try {
      final res = await ApiClient.dio.get('/kyc/status');
      final data = res.data['data'] ?? res.data;
      setState(() => _kycStatus = data['status'] ?? 'NAO_ENVIADO');
    } catch (_) {}
  }

  Future<void> _submit() async {
    setState(() => _isLoading = true);
    try {
      // In a real implementation, upload document and selfie first
      await ApiClient.dio.post('/kyc/submit', data: {
        'documento_url': 'https://placeholder.com/doc.jpg',
        'selfie_url': 'https://placeholder.com/selfie.jpg',
      });
      setState(() { _kycStatus = 'PENDENTE'; _isLoading = false; });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Documentos enviados! Análise em até 2 dias úteis.'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verificação de identidade'), leading: BackButton(onPressed: () => context.pop())),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _statusColor.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(_statusIcon, color: _statusColor, size: 28),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_statusTitle, style: TextStyle(fontWeight: FontWeight.w700, color: _statusColor)),
                        Text(_statusDesc, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            if (_kycStatus == 'NAO_ENVIADO' || _kycStatus == 'RECUSADO') ...[
              _Step(number: 1, title: 'Documento de identidade', subtitle: 'CNH ou RG (frente e verso)', icon: Icons.badge_outlined),
              const SizedBox(height: 12),
              _Step(number: 2, title: 'Selfie com documento', subtitle: 'Segure o documento próximo ao rosto', icon: Icons.face_outlined),
              const SizedBox(height: 32),
              AppButton(
                label: 'Enviar para verificação',
                onPressed: _submit,
                isLoading: _isLoading,
              ),
            ] else if (_kycStatus == 'PENDENTE') ...[
              const Center(
                child: Column(
                  children: [
                    SizedBox(height: 20),
                    Icon(Icons.hourglass_top_rounded, size: 64, color: AppColors.warning),
                    SizedBox(height: 12),
                    Text('Análise em andamento', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text('Prazo: 1-2 dias úteis', style: TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ] else if (_kycStatus == 'APROVADO') ...[
              const Center(
                child: Column(
                  children: [
                    SizedBox(height: 20),
                    Icon(Icons.verified_user_rounded, size: 64, color: AppColors.success),
                    SizedBox(height: 12),
                    Text('Identidade verificada!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text('Você pode enviar propostas e receber pagamentos', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color get _statusColor => switch (_kycStatus) {
    'APROVADO' => AppColors.success,
    'PENDENTE' => AppColors.warning,
    'RECUSADO' => AppColors.error,
    _ => AppColors.textSecondary,
  };

  IconData get _statusIcon => switch (_kycStatus) {
    'APROVADO' => Icons.verified_user_rounded,
    'PENDENTE' => Icons.hourglass_top_rounded,
    'RECUSADO' => Icons.gpp_bad_rounded,
    _ => Icons.shield_outlined,
  };

  String get _statusTitle => switch (_kycStatus) {
    'APROVADO' => 'KYC Aprovado',
    'PENDENTE' => 'Aguardando análise',
    'RECUSADO' => 'Verificação recusada',
    _ => 'Verificação necessária',
  };

  String get _statusDesc => switch (_kycStatus) {
    'APROVADO' => 'Sua identidade foi verificada com sucesso',
    'PENDENTE' => 'Seus documentos estão em análise',
    'RECUSADO' => 'Seus documentos foram recusados. Tente novamente.',
    _ => 'Envie seus documentos para começar a receber serviços',
  };
}

class _Step extends StatelessWidget {
  final int number;
  final String title;
  final String subtitle;
  final IconData icon;

  const _Step({required this.number, required this.title, required this.subtitle, required this.icon});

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
            decoration: BoxDecoration(color: AppColors.dark, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Passo $number: $title', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const Icon(Icons.upload_outlined, color: AppColors.primary),
        ],
      ),
    );
  }
}
