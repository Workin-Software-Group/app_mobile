import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/workin_icon.dart';
import '../../schedule/widgets/schedule_shared_widgets.dart';
import '../../schedule/widgets/schedule_sheet.dart';
import '../models/notificacao_prefs.dart';
import '../services/agenda_reminder_scheduler.dart';

Future<void> showLembreteAgendaSheet({
  required BuildContext context,
  required int selecionado,
  required ValueChanged<int> onSelecionar,
}) {
  return showScheduleSheet<void>(
    context: context,
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Text(
              'Lembrete da agenda',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              'Este aviso vale só para este item da agenda.',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
          ),
          for (final minutos in opcoesAntecedenciaAgenda)
            ListTile(
              title: Text(rotuloAntecedenciaAgenda(minutos)),
              selected: minutos == selecionado,
              selectedColor: AppColors.dark,
              trailing: minutos == selecionado
                  ? const WorkinIcon(
                      WorkinIcons.check,
                      color: AppColors.primary,
                    )
                  : null,
              onTap: () {
                onSelecionar(minutos);
                Navigator.pop(ctx);
              },
            ),
        ],
      ),
    ),
  );
}

class AgendaLembretePicker extends StatelessWidget {
  const AgendaLembretePicker({
    super.key,
    required this.minutos,
    required this.onChanged,
    this.enabled = true,
  });

  final int minutos;
  final ValueChanged<int> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SchedulePickerTile(
      icon: WorkinIcons.sino,
      label: 'Lembrete',
      value: rotuloAntecedenciaAgenda(minutos),
      onTap: enabled
          ? () => showLembreteAgendaSheet(
              context: context,
              selecionado: minutos,
              onSelecionar: (valor) async {
                if (valor >= 0) {
                  await AgendaReminderScheduler.instance.pedirPermissao();
                }
                onChanged(valor);
              },
            )
          : null,
    );
  }
}
