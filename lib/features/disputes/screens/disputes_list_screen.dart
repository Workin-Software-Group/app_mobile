import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_avatar.dart';
import '../models/dispute_model.dart';
import '../services/dispute_response_parser.dart';

final disputesProvider = FutureProvider<List<DisputeModel>>((ref) async {
  final res = await ApiClient.dio.get('/disputes');
  return parseDisputeList(
    res.data,
  ).map(DisputeModel.fromJson).toList(growable: false);
});

class DisputesListScreen extends ConsumerWidget {
  const DisputesListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final disputesAsync = ref.watch(disputesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text(
          'Disputas',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: disputesAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (_, _) =>
            const Center(child: Text('Nao foi possivel carregar as disputas.')),
        data: (disputes) {
          if (disputes.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.successLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.verified_user_rounded,
                      size: 40,
                      color: AppColors.success,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Nenhuma disputa',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Você não tem disputas abertas.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => ref.refresh(disputesProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: disputes.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _DisputeCard(dispute: disputes[i]),
            ),
          );
        },
      ),
    );
  }
}

class _DisputeCard extends StatelessWidget {
  final DisputeModel dispute;

  const _DisputeCard({required this.dispute});

  @override
  Widget build(BuildContext context) {
    final isActive = dispute.status != 'FINALIZADA';
    final statusColor = switch (dispute.status) {
      'EM_ANALISE' => AppColors.warning,
      'FINALIZADA' => AppColors.success,
      _ => AppColors.error,
    };

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => context.push('/disputes/${dispute.id}'),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(
              color: isActive
                  ? AppColors.error.withValues(alpha: 0.2)
                  : AppColors.border,
            ),
            borderRadius: BorderRadius.circular(16),
            color: isActive
                ? AppColors.errorLight.withValues(alpha: 0.5)
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      dispute.statusLabel.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: statusColor,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    dispute.codigoDisputa,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                dispute.motivo.isNotEmpty
                    ? (dispute.motivo.length > 70
                          ? '${dispute.motivo.substring(0, 70)}...'
                          : dispute.motivo)
                    : 'Serviço não concluído conforme combinado',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  AppAvatar(
                    name: dispute.clienteNome,
                    imageUrl: dispute.clienteFoto,
                    radius: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    dispute.clienteNome,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Text(
                    ' vs ',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textTertiary,
                    ),
                  ),
                  AppAvatar(
                    name: dispute.prestadorNome,
                    imageUrl: dispute.prestadorFoto,
                    radius: 14,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      dispute.prestadorNome,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    AppFormatters.currency(dispute.valorEmRetencao),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (dispute.criadoEm != null) ...[
                const SizedBox(height: 8),
                Text(
                  AppFormatters.timeAgo(dispute.criadoEm!),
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
    );
  }
}
