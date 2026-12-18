import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/workin_icon.dart';
import '../providers/schedule_provider.dart';

class ScheduleBlocksView extends ConsumerWidget {
  final Future<void> Function() onRefresh;

  const ScheduleBlocksView({super.key, required this.onRefresh});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blocksAsync = ref.watch(blocksProvider);
    return blocksAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
      error: (_, _) => Center(
        child: TextButton(
          onPressed: () => onRefresh(),
          child: const Text('Erro ao carregar. Tentar novamente'),
        ),
      ),
      data: (blocks) {
        if (blocks.isEmpty) {
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: onRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 120),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    WorkinIcon(
                      WorkinIcons.bloqueado,
                      size: 56,
                      color: AppColors.border,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Nenhum bloqueio cadastrado',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Use o + para bloquear períodos de indisponibilidade',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: onRefresh,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: blocks.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final b = blocks[i];
              return DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 40,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Center(
                          child: WorkinIcon(
                            WorkinIcons.bloqueado,
                            color: AppColors.textSecondary,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${AppFormatters.date(b.inicio)} — ${AppFormatters.date(b.fim)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '${AppFormatters.time(b.inicio)} às ${AppFormatters.time(b.fim)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const WorkinIcon(
                        WorkinIcons.excluir,
                        color: AppColors.error,
                        size: 20,
                      ),
                      onPressed: () async {
                        try {
                          await ApiClient.dio.delete(
                            '/schedule/blocks/${Uri.encodeComponent(b.id)}',
                          );
                          ref.invalidate(blocksProvider);
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Não foi possível remover o bloqueio.',
                                ),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}