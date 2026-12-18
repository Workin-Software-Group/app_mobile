import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../models/schedule_event.dart';
import 'schedule_week_view.dart';

class ScheduleMonthView extends StatelessWidget {
  final DateTime selectedDay;
  final Map<DateTime, List<ScheduleEvent>> eventsByDay;
  final ValueChanged<DateTime> onDayTap;
  final Future<void> Function() onRefresh;

  const ScheduleMonthView({
    super.key,
    required this.selectedDay,
    required this.eventsByDay,
    required this.onDayTap,
    required this.onRefresh,
  });

  static const _weekdays = ['SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB', 'DOM'];

  @override
  Widget build(BuildContext context) {
    final first = monthStartFor(selectedDay);
    final firstCell = weekStartFor(first);
    final last = DateTime(first.year, first.month + 1, 0);
    final rowCount = (first.weekday - 1 + last.day + 6) ~/ 7;
    final today = DateTime.now();

    return Column(
      children: [
        ColoredBox(
          color: AppColors.surface,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                for (final day in _weekdays)
                  Expanded(
                    child: Text(
                      day,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: onRefresh,
            child: GridView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisExtent: 56,
              ),
              itemCount: rowCount * 7,
              itemBuilder: (context, index) {
                final day = addCalendarDays(firstCell, index);
                final isToday = sameDay(day, today);
                final isSelected = sameDay(day, selectedDay);
                final inMonth = day.month == first.month;
                final events = eventsByDay[day] ?? const <ScheduleEvent>[];
                return DecoratedBox(
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: Semantics(
                    selected: isSelected,
                    label:
                        '${AppFormatters.date(day)} · ${events.length} na agenda',
                    child: InkWell(
                      onTap: () => onDayTap(day),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox.square(
                            dimension: 28,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.primary : null,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  '${day.day}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: isSelected
                                        ? AppColors.textLight
                                        : isToday
                                        ? AppColors.primary
                                        : inMonth
                                        ? AppColors.textPrimary
                                        : AppColors.textTertiary,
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
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
