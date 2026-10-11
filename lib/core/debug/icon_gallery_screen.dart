import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../widgets/workin_icon.dart';

/// Galeria para revisar os ícones Workin. Rota só registrada em debug.
class IconGalleryScreen extends StatelessWidget {
  const IconGalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ícones Workin')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: WorkinIcons.values.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (_, i) {
          final icon = WorkinIcons.values[i];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Expanded(child: Text(icon.name)),
                _Amostra(
                  icon: icon,
                  fundo: AppColors.surface,
                  cor: AppColors.textPrimary,
                ),
                const SizedBox(width: 8),
                _Amostra(
                  icon: icon,
                  fundo: AppColors.dark,
                  cor: Colors.white,
                  accent: AppColors.primary,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Amostra extends StatelessWidget {
  const _Amostra({
    required this.icon,
    required this.fundo,
    required this.cor,
    this.accent,
  });

  final WorkinIcons icon;
  final Color fundo;
  final Color cor;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          WorkinIcon(
            icon,
            size: 24,
            color: cor,
            accentColor: accent,
            maskColor: fundo,
          ),
          const SizedBox(width: 8),
          WorkinIcon(
            icon,
            size: 48,
            color: cor,
            accentColor: accent,
            maskColor: fundo,
          ),
        ],
      ),
    );
  }
}
