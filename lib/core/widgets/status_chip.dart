import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../utils/formatters.dart';

class StatusChip extends StatelessWidget {
  final String status;
  final double fontSize;

  const StatusChip({super.key, required this.status, this.fontSize = 11});

  @override
  Widget build(BuildContext context) {
    final (color, bg) = _obterCores(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        AppFormatters.statusLabel(status),
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  (Color, Color) _obterCores(String status) {
    return switch (status) {
      'AGENDADO' => (AppColors.statusAgendado, AppColors.infoLight),
      'EM_ANDAMENTO' => (AppColors.statusEmAndamento, AppColors.warningLight),
      'CONCLUIDO' => (AppColors.statusConcluido, AppColors.successLight),
      'FINALIZADO' => (AppColors.statusConcluido, AppColors.successLight),
      'CANCELADO' => (AppColors.statusCancelado, AppColors.errorLight),
      'EM_DISPUTA' => (AppColors.error, AppColors.errorLight),
      'ABERTA' => (AppColors.info, AppColors.infoLight),
      'EM_NEGOCIACAO' => (AppColors.warning, AppColors.warningLight),
      'FECHADA' => (AppColors.textSecondary, AppColors.surfaceVariant),
      'ENVIADA' => (AppColors.info, AppColors.infoLight),
      'ACEITA' => (AppColors.success, AppColors.successLight),
      'RECUSADA' => (AppColors.error, AppColors.errorLight),
      'CONTRAPROPOSTA' => (AppColors.warning, AppColors.warningLight),
      'AGUARDANDO_AGENDAMENTO' => (AppColors.info, AppColors.infoLight),
      'AGUARDANDO_PAGAMENTO' => (AppColors.warning, AppColors.warningLight),
      'PAGAMENTO_CONFIRMADO' => (AppColors.success, AppColors.successLight),
      'PENDENTE' => (AppColors.warning, AppColors.warningLight),
      'APROVADO' => (AppColors.success, AppColors.successLight),
      'RECUSADO' => (AppColors.error, AppColors.errorLight),
      _ => (AppColors.textSecondary, AppColors.surfaceVariant),
    };
  }
}

class UrgencyChip extends StatelessWidget {
  final String urgency;

  const UrgencyChip({super.key, required this.urgency});

  @override
  Widget build(BuildContext context) {
    final (color, bg, label) = switch (urgency) {
      'ALTA' => (AppColors.error, AppColors.errorLight, 'Urgente'),
      'MEDIA' => (AppColors.warning, AppColors.warningLight, 'Média'),
      'BAIXA' => (AppColors.textSecondary, AppColors.surfaceVariant, 'Baixa'),
      _ => (AppColors.textSecondary, AppColors.surfaceVariant, 'Desconhecida'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
