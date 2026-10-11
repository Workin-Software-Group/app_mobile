import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'workin_icon.dart';

/// Folha inferior de confirmação (padrão do app). Retorna `true` só quando o
/// usuário toca em [confirmar]; X, [cancelar], arrastar ou tocar fora → `false`.
Future<bool> mostrarConfirmacao(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  String confirmar = 'Confirmar',
  String cancelar = 'Cancelar',
}) async {
  final resultado = await showModalBottomSheet<bool>(
    context: context,
    // Navegador raiz: cobre também a barra de navegação do ShellRoute.
    useRootNavigator: true,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      // Mantém a fonte do tema (ex.: Inter) ao ajustar tamanho e peso.
      final rotulo = Theme.of(ctx).textTheme.labelLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      );
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                tooltip: 'Fechar',
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft,
                onPressed: () => Navigator.of(ctx).pop(false),
                icon: const WorkinIcon(
                  WorkinIcons.fechar,
                  size: 26,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                titulo,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                mensagem,
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: rotulo,
                  ),
                  child: Text(confirmar),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    textStyle: rotulo,
                  ),
                  child: Text(cancelar),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  return resultado ?? false;
}
