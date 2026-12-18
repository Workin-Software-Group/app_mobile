import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../models/schedule_event.dart';

class ScheduleWeekStrip extends StatelessWidget {
  final DateTime weekStart;
  final DateTime selectedDay;
  final Map<DateTime, List<ScheduleEvent>> eventsByDay;
  final ValueChanged<DateTime> onDayTap;
  final double leadingWidth;

  const ScheduleWeekStrip({
    super.key,
    required this.weekStart,
    required this.selectedDay,
    required this.eventsByDay,
    required this.onDayTap,
    this.leadingWidth = 44,
  });

  static const _weekdays = ['SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB', 'DOM'];

  @override
  Widget build(BuildContext context) {
    final hoje = DateTime.now();
    return ColoredBox(
      color: AppColors.surface,
      child: Padding(
        padding: EdgeInsets.only(left: leadingWidth),
        child: Row(
          children: List.generate(7, (index) {
            final day = addCalendarDays(weekStart, index);
            final selecionado = sameDay(day, selectedDay);
            final isToday = sameDay(day, hoje);
            final events = eventsByDay[day] ?? const <ScheduleEvent>[];
            return Expanded(
              child: Semantics(
                selected: selecionado,
                label: '${AppFormatters.date(day)}, ${events.length} na agenda',
                child: InkWell(
                  onTap: () => onDayTap(day),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        Text(
                          _weekdays[index],
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        SizedBox.square(
                          dimension: 28,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selecionado ? AppColors.primary : null,
                            ),
                            child: Center(
                              child: Text(
                                '${day.day}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: selecionado
                                      ? AppColors.textLight
                                      : isToday
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        ScheduleDayDots(events: events),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class ScheduleDayDots extends StatelessWidget {
  final List<ScheduleEvent> events;

  const ScheduleDayDots({super.key, required this.events});

  @override
  Widget build(BuildContext context) {
    final colors = events.map((event) => event.color).toSet().take(3);
    return SizedBox(
      height: 8,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final color in colors)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: DecoratedBox(
                decoration: BoxDecoration(shape: BoxShape.circle, color: color),
                child: const SizedBox.square(dimension: 4),
              ),
            ),
        ],
      ),
    );
  }
}
