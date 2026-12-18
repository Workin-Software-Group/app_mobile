import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/workin_icon.dart';
import '../models/schedule_event.dart';
import 'personal_event_sheet.dart';

class ScheduleEventTile extends StatelessWidget {
  final ScheduleEvent event;
  final DateTime day;
  final bool isProvider;
  final bool isNext;

  const ScheduleEventTile({
    super.key,
    required this.event,
    required this.day,
    required this.isProvider,
    this.isNext = false,
  });

  @override
  Widget build(BuildContext context) {
    final nextDay = addCalendarDays(day, 1);
    final start = event.inicio.isBefore(day)
        ? '00:00'
        : AppFormatters.time(event.inicio);
    final end = !event.fim.isBefore(nextDay)
        ? '24:00'
        : AppFormatters.time(event.fim);
    final onTap = event.isBlock
        ? null
        : event.isPersonal
        ? () => showPersonalEventDetails(context, event)
        : () => context.push(
            '${isProvider ? '/provider' : '/client'}/orders/${Uri.encodeComponent(event.id)}',
          );
    final subtitle = [
      if (isNext)
        'Próximo serviço'
      else if (event.isPersonal)
        'Compromisso pessoal'
      else if (event.statusLabel != null)
        AppFormatters.statusLabel(event.status),
      ?event.clienteNome,
    ].join(' · ');

    return Material(
      color: isNext ? AppColors.primaryLight : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          child: Row(
            children: [
              SizedBox(
                width: 62,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.diaInteiro ? 'Dia inteiro' : start,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (!event.diaInteiro)
                      Text(
                        'até $end',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                width: 3,
                height: 30,
                margin: const EdgeInsets.only(left: 4, right: 10),
                decoration: BoxDecoration(
                  color: event.color,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.isBlock ? 'Horário bloqueado' : event.titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: isNext
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          fontWeight: isNext
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),
              if (onTap != null)
                const WorkinIcon(
                  WorkinIcons.chevronDireita,
                  color: AppColors.textSecondary,
                  size: 16,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
