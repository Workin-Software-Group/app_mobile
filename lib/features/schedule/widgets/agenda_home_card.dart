import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/home_notice.dart';
import '../../../core/utils/formatters.dart';
import '../models/schedule_event.dart';
import '../providers/schedule_provider.dart';
import 'agendar_servico_sheet.dart';
import 'schedule_event_tile.dart';
import 'schedule_refresh_errors.dart';
import '../../../core/widgets/workin_icon.dart';

class AgendaHomeCard extends ConsumerStatefulWidget {
  const AgendaHomeCard({super.key});

  @override
  ConsumerState<AgendaHomeCard> createState() => _AgendaHomeCardState();
}

class _AgendaHomeCardState extends ConsumerState<AgendaHomeCard> {
  late DateTime _selected;

  static const _dayLabels = ['SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB', 'DOM'];

  @override
  void initState() {
    super.initState();
    _selected = startOfDay(DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    listenScheduleRefreshErrors(ref, context, isProvider: true);
    final weekStart = weekStartFor(_selected);
    final weekEnd = weekStart.add(const Duration(days: 7));
    final eventsAsync = ref.watch(
      scheduleByDayProvider((start: weekStart, end: weekEnd, isProvider: true)),
    );
    final eventsByDay = eventsAsync.valueOrNull;
    final dayEvents =
        eventsByDay?[startOfDay(_selected)] ?? const <ScheduleEvent>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Agenda',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
            ),
            TextButton(
              onPressed: () => context.push('/provider/schedule'),
              child: const Text('Calendário'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8E8E6)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Semana anterior',
                    onPressed: () => setState(
                      () => _selected = _selected.subtract(
                        const Duration(days: 7),
                      ),
                    ),
                    icon: const WorkinIcon(WorkinIcons.chevronEsquerda),
                  ),
                  Expanded(
                    child: Text(
                      AppFormatters.date(_selected),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Próxima semana',
                    onPressed: () => setState(
                      () => _selected = _selected.add(const Duration(days: 7)),
                    ),
                    icon: const WorkinIcon(WorkinIcons.chevronDireita),
                  ),
                ],
              ),
              Row(
                children: List.generate(7, (index) {
                  final day = weekStart.add(Duration(days: index));
                  final isSel = sameDay(day, _selected);
                  final isToday = sameDay(day, DateTime.now());
                  final hasEvents =
                      eventsByDay?[startOfDay(day)]?.isNotEmpty ?? false;
                  return Expanded(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () =>
                            setState(() => _selected = startOfDay(day)),
                        borderRadius: BorderRadius.circular(10),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: isSel
                                ? AppColors.dark
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            children: [
                              Text(
                                _dayLabels[index],
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: isSel
                                      ? Colors.white
                                      : AppColors.textTertiary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${day.day}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: isSel
                                      ? Colors.white
                                      : isToday
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: hasEvents
                                      ? (isSel
                                            ? Colors.white
                                            : AppColors.primary)
                                      : Colors.transparent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        eventsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
                strokeWidth: 2,
              ),
            ),
          ),
          error: (_, _) => HomeNotice(
            icon: WorkinIcons.atualizar,
            label: 'Não foi possível carregar a agenda. Tentar novamente',
            onTap: () => invalidateSchedule(ref),
          ),
          data: (_) {
            if (dayEvents.isEmpty) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE8E8E6)),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Nenhum serviço neste dia',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => context.go('/provider/requests'),
                              child: const Text('Por solicitação'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => showAgendarServicoSheet(
                                context,
                                initialDate: _selected,
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.dark,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Agendar'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }
            return Column(
              children: [
                ...dayEvents.map(
                  (event) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ScheduleEventTile(event: event, isProvider: true),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => showAgendarServicoSheet(
                      context,
                      initialDate: _selected,
                    ),
                    icon: const WorkinIcon(WorkinIcons.mais, size: 18),
                    label: const Text('Agendar'),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
