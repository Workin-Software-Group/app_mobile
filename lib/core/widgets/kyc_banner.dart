import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_colors.dart';
import '../providers/kyc_status_provider.dart';
import 'workin_icon.dart';

/// Aviso fixo no topo da tela inicial enquanto o KYC não está aprovado.
/// Some quando aprovado (ou se o status não carregar).
class KycBanner extends ConsumerWidget {
  const KycBanner({super.key, required this.textoAprovacao});

  /// O que fica bloqueado sem a aprovação (varia entre cliente e prestador).
  final String textoAprovacao;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(kycStatusProvider).valueOrNull;
    if (status == null || status == KycStatus.aprovado) {
      return const SizedBox.shrink();
    }

    final pendente = status == KycStatus.pendente;
    final recusado = status == KycStatus.recusado;
    final cor = recusado ? AppColors.error : AppColors.warning;
    final fundo = recusado ? AppColors.errorLight : AppColors.warningLight;
    final (titulo, texto) = switch (status) {
      KycStatus.pendente => (
        'Verificação em análise',
        'Aguarde a aprovação do KYC. $textoAprovacao',
      ),
      KycStatus.recusado => (
        'Verificação recusada',
        'Envie seus documentos novamente. $textoAprovacao',
      ),
      _ => (
        'Aprovação do KYC obrigatória',
        'Verifique sua identidade. $textoAprovacao',
      ),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: fundo,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push('/onboarding/kyc'),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cor.withValues(alpha: 0.5)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WorkinIcon(
                  pendente ? WorkinIcons.ampulheta : WorkinIcons.escudoAlerta,
                  color: cor,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: cor,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        texto,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (!pendente) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Verificar agora →',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: cor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
