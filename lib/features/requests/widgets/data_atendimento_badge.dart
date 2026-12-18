import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/workin_icon.dart';

class DataAtendimentoBadge extends StatelessWidget {
  final DateTime data;
  final String? hora;
  final bool compacto;

  const DataAtendimentoBadge({
    super.key,
    required this.data,
    this.hora,
    this.compacto = false,
  });

  String get _texto {
    final dia = compacto
        ? '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}'
        : AppFormatters.date(data);
    if (hora == null) return compacto ? dia : 'Para $dia';
    return compacto ? '$dia · $hora' : 'Para $dia às $hora';
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Data do atendimento: $_texto',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(compacto ? 999 : 8),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compacto ? 8 : 8,
            vertical: compacto ? 4 : 5,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const WorkinIcon(
                WorkinIcons.agenda,
                size: 15,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  _texto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
