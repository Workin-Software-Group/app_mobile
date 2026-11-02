import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import 'workin_icon.dart';

/// Aviso tocável da tela inicial: linha com borda, ícone num círculo lilás,
/// texto e seta (padrão das listas do Perfil e das Solicitações).
class HomeNotice extends StatelessWidget {
  final String label;
  final WorkinIcons icon;
  final VoidCallback onTap;

  const HomeNotice({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: WorkinIcon(
                    icon,
                    size: 22,
                    color: AppColors.primary,
                    maskColor: AppColors.primaryLight,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const WorkinIcon(
                WorkinIcons.chevronDireita,
                size: 18,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
