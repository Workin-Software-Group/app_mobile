import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/navegacao.dart';
import '../models/provider_model.dart';
import '../widgets/provider_list_card.dart';

class AiRecommendationsScreen extends StatelessWidget {
  final List<ProviderModel> providers;
  final String? query;

  const AiRecommendationsScreen({
    super.key,
    required this.providers,
    this.query,
  });

  @override
  Widget build(BuildContext context) {
    final busca = query?.trim() ?? '';
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(onPressed: () => voltar(context)),
        title: Column(
          children: [
            const Text(
              'Indicações da IA',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (busca.isNotEmpty)
              Text(
                busca,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
      ),
      body: providers.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Nenhuma indicação disponível. Faça uma nova busca na IA.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: providers.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, index) => ProviderListCard(
                provider: providers[index],
                isAiSuggested: true,
              ),
            ),
    );
  }
}
