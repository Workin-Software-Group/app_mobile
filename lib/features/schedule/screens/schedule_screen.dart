import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../models/schedule_event.dart';
import '../providers/schedule_provider.dart';
import '../widgets/agendar_servico_sheet.dart';
import '../widgets/schedule_event_tile.dart';
import '../widgets/schedule_refresh_errors.dart';
import '../widgets/schedule_sheet.dart';
import '../../../core/widgets/workin_icon.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  final bool isProvider;

  const ScheduleScreen({super.key, this.isProvider = true});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  late DateTime _selectedDate;
  late int _tabIndex;
  static const _providerTabs = ['Dia', 'Semana', 'Mês', 'Bloqueios'];
  static const _clientTabs = ['Dia', 'Semana', 'Mês'];

  @override
  void initState() {
    super.initState();
    final tabs = widget.isProvider ? _providerTabs : _clientTabs;
    _tab = TabController(length: tabs.length, vsync: this, initialIndex: 1);
    _tabIndex = _tab.index;
    _selectedDate = startOfDay(DateTime.now());
    _tab.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _tab.removeListener(_onTabChanged);
    _tab.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tab.indexIsChanging || _tab.index == _tabIndex) return;
    setState(() => _tabIndex = _tab.index);
  }

  DateTime get _weekStart => weekStartFor(_selectedDate);
  DateTime get _monthStart => monthStartFor(_selectedDate);
  int get _selectedDay => _selectedDate.weekday - 1;

  @override
  Widget build(BuildContext context) {
    listenScheduleRefreshErrors(ref, context, isProvider: widget.isProvider);
    final weekRange = (
      start: _weekStart,
      end: _weekStart.add(const Duration(days: 7)),
      isProvider: widget.isProvider,
    );
    final monthRange = (
      start: _monthStart,
      end: DateTime(_monthStart.year, _monthStart.month + 1),
      isProvider: widget.isProvider,
    );
    final weekAsync = ref.watch(scheduleRangeProvider(weekRange));
    final weekByDay =
        ref.watch(scheduleByDayProvider(weekRange)).valueOrNull ??
        const <DateTime, List<ScheduleEvent>>{};
    final monthByDayAsync = ref.watch(scheduleByDayProvider(monthRange));
    final tabs = widget.isProvider ? _providerTabs : _clientTabs;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(onPressed: () => context.pop()),
        title: Column(
          children: [
            const Text(
              'Agenda',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            Text(
              _subtitle(),
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          if (_tab.index < 3) ...[
            IconButton(
              tooltip: 'Anterior',
              icon: const WorkinIcon(WorkinIcons.chevronEsquerda),
              onPressed: _goPrevious,
            ),
            IconButton(
              tooltip: 'Próximo',
              icon: const WorkinIcon(WorkinIcons.chevronDireita),
              onPressed: _goNext,
            ),
          ],
          IconButton(
            tooltip: 'Hoje',
            icon: const WorkinIcon(WorkinIcons.agenda),
            onPressed: () =>
                setState(() => _selectedDate = startOfDay(DateTime.now())),
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          labelColor: AppColors.textPrimary,
          unselectedLabelColor: AppColors.textTertiary,
          indicatorColor: AppColors.primary,
          indicatorWeight: 2.5,
          labelStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          tabs: tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      floatingActionButton: widget.isProvider
          ? FloatingActionButton(
              onPressed: _showAddMenu,
              backgroundColor: AppColors.primary,
              child: const WorkinIcon(WorkinIcons.mais, color: AppColors.dark),
            )
          : null,
      body: TabBarView(
        controller: _tab,
        children: [
          _DayView(
            dayEvents: weekByDay[startOfDay(_selectedDate)] ?? const [],
            day: _selectedDate,
            isProvider: widget.isProvider,
            onPreviousDay: () => setState(
              () => _selectedDate = _selectedDate.subtract(
                const Duration(days: 1),
              ),
            ),
            onNextDay: () => setState(
              () => _selectedDate = _selectedDate.add(const Duration(days: 1)),
            ),
            loading: weekAsync.isLoading,
            error: weekAsync.hasError,
            onRetry: () => invalidateSchedule(ref),
          ),
          _WeekView(
            weekStart: _weekStart,
            selectedDay: _selectedDay,
            onDayTap: (i) {
              setState(
                () => _selectedDate = startOfDay(
                  _weekStart.add(Duration(days: i)),
                ),
              );
              _tab.animateTo(0);
            },
            eventsAsync: weekAsync,
            eventsByDay: weekByDay,
            isProvider: widget.isProvider,
          ),
          _MonthView(
            month: _monthStart,
            eventsByDayAsync: monthByDayAsync,
            onPreviousMonth: _goPrevious,
            onNextMonth: _goNext,
            onDayTap: (day) {
              setState(() => _selectedDate = startOfDay(day));
              _tab.animateTo(0);
            },
          ),
          if (widget.isProvider) const _BlocksView(),
        ],
      ),
    );
  }

  String _subtitle() {
    final weekEnd = _weekStart.add(const Duration(days: 6));
    return switch (_tab.index) {
      0 => AppFormatters.date(_selectedDate),
      2 => AppFormatters.monthYear(_monthStart),
      3 => 'Bloqueios de disponibilidade',
      _ =>
        _weekStart.month == weekEnd.month
            ? '${_weekStart.day}-${weekEnd.day} ${_monthAbbr(_weekStart.month)}'
            : '${_weekStart.day} ${_monthAbbr(_weekStart.month)} – ${weekEnd.day} ${_monthAbbr(weekEnd.month)}',
    };
  }

  void _goPrevious() {
    setState(() {
      _selectedDate = switch (_tab.index) {
        0 => _selectedDate.subtract(const Duration(days: 1)),
        2 => DateTime(_monthStart.year, _monthStart.month - 1, 1),
        _ => _selectedDate.subtract(const Duration(days: 7)),
      };
    });
  }

  void _goNext() {
    setState(() {
      _selectedDate = switch (_tab.index) {
        0 => _selectedDate.add(const Duration(days: 1)),
        2 => DateTime(_monthStart.year, _monthStart.month + 1, 1),
        _ => _selectedDate.add(const Duration(days: 7)),
      };
    });
  }

  Future<void> _showAddMenu() async {
    final action = await showScheduleSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const WorkinIcon(WorkinIcons.agendaConfirmada),
              title: const Text('Agendar serviço (OS paga)'),
              onTap: () => Navigator.pop(ctx, 'schedule'),
            ),
            ListTile(
              leading: const WorkinIcon(WorkinIcons.documento),
              title: const Text('Agendar a partir de solicitação'),
              onTap: () => Navigator.pop(ctx, 'request'),
            ),
            ListTile(
              leading: const WorkinIcon(WorkinIcons.bloqueado),
              title: const Text('Bloquear horário'),
              onTap: () => Navigator.pop(ctx, 'block'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'request') {
      context.go('/provider/requests');
      return;
    }
    if (action == 'schedule') {
      await showAgendarServicoSheet(context, initialDate: _selectedDate);
      return;
    }
    final created = await showScheduleSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AddBlockSheet(initialDate: _selectedDate),
    );
    if (created == true) invalidateSchedule(ref);
  }

  String _monthAbbr(int m) => const [
    'jan',
    'fev',
    'mar',
    'abr',
    'mai',
    'jun',
    'jul',
    'ago',
    'set',
    'out',
    'nov',
    'dez',
  ][m - 1];
}

class _WeekView extends StatelessWidget {
  final DateTime weekStart;
  final int selectedDay;
  final void Function(int) onDayTap;
  final AsyncValue<List<ScheduleEvent>> eventsAsync;
  final Map<DateTime, List<ScheduleEvent>> eventsByDay;
  final bool isProvider;

  const _WeekView({
    required this.weekStart,
    required this.selectedDay,
    required this.onDayTap,
    required this.eventsAsync,
    required this.eventsByDay,
    required this.isProvider,
  });

  static const _dayLabels = ['SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB', 'DOM'];
  static const _startHour = 8;
  static const _endHour = 20;
  static const _horasUteisNaSemana = (_endHour - _startHour) * 7;
  static const _hourHeight = 60.0;

  @override
  Widget build(BuildContext context) {
    final events = eventsAsync.valueOrNull;
    final totalOs = events?.where((item) => !item.isBlock).length;
    final horasOcupadas = events?.fold<double>(
      0,
      (sum, item) => sum + item.durationHours,
    );

    return Column(
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: const Row(
            children: [
              _LegendDot(color: AppColors.info, label: 'Agendado'),
              SizedBox(width: 16),
              _LegendDot(color: AppColors.primary, label: 'Em andamento'),
              SizedBox(width: 16),
              _LegendDot(color: AppColors.textSecondary, label: 'Bloqueado'),
            ],
          ),
        ),
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: List.generate(7, (i) {
              final day = weekStart.add(Duration(days: i));
              final isSel = i == selectedDay;
              final isToday = sameDay(day, DateTime.now());
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: () => onDayTap(i),
                      borderRadius: BorderRadius.circular(10),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: isSel ? AppColors.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          children: [
                            Text(
                              _dayLabels[i],
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: isSel
                                    ? AppColors.dark
                                    : AppColors.textTertiary,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${day.day}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: isSel
                                    ? AppColors.dark
                                    : isToday
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            if (eventsByDay[startOfDay(day)]?.isNotEmpty ??
                                false)
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: isSel
                                      ? AppColors.dark
                                      : AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              )
                            else
                              const SizedBox(height: 5),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: SingleChildScrollView(
            child: SizedBox(
              height: (_endHour - _startHour) * _hourHeight + 20,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 44,
                    child: Column(
                      children: List.generate(_endHour - _startHour, (i) {
                        return SizedBox(
                          height: _hourHeight,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 4, right: 8),
                            child: Text(
                              '${_startHour + i}h',
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.textTertiary,
                              ),
                              textAlign: TextAlign.right,
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  ...List.generate(7, (dayIdx) {
                    final day = weekStart.add(Duration(days: dayIdx));
                    final dayEvents =
                        eventsByDay[startOfDay(day)] ?? const <ScheduleEvent>[];
                    return Expanded(
                      child: Stack(
                        children: [
                          Column(
                            children: List.generate(
                              _endHour - _startHour,
                              (_) => Container(
                                height: _hourHeight,
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color: AppColors.border,
                                      width: 0.5,
                                    ),
                                  ),
                                  color: dayIdx == selectedDay
                                      ? AppColors.primary.withValues(
                                          alpha: 0.03,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                          ),
                          ...dayEvents.map((event) {
                            final top =
                                (event.startHourFraction - _startHour) *
                                _hourHeight;
                            final height =
                                event.durationHours * _hourHeight - 3;
                            return Positioned(
                              top: top,
                              left: 2,
                              right: 2,
                              height: height.clamp(18, 200),
                              child: Material(
                                color: event.color,
                                borderRadius: BorderRadius.circular(6),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: event.isBlock
                                      ? null
                                      : () => context.push(
                                          '${isProvider ? '/provider' : '/client'}/orders/${Uri.encodeComponent(event.id)}',
                                        ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: Text(
                                      event.titulo,
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        color: event.textColor,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 3,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              _StatBox(
                label: 'OS NA SEMANA',
                value: totalOs == null ? '—' : '$totalOs',
              ),
              const _StatDivider(),
              _StatBox(
                label: 'HORAS OCUPADAS',
                value: horasOcupadas == null
                    ? '—'
                    : formatOccupiedHours(horasOcupadas),
              ),
              const _StatDivider(),
              _StatBox(
                label: 'HORAS LIVRES',
                value: horasOcupadas == null
                    ? '—'
                    : formatOccupiedHours(
                        (_horasUteisNaSemana - horasOcupadas).clamp(
                          0,
                          _horasUteisNaSemana,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label, value;

  const _StatBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              color: AppColors.textTertiary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 36,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: AppColors.border,
    );
  }
}

class _DayView extends StatelessWidget {
  final List<ScheduleEvent> dayEvents;
  final DateTime day;
  final bool isProvider;
  final VoidCallback onPreviousDay;
  final VoidCallback onNextDay;
  final bool loading;
  final bool error;
  final VoidCallback onRetry;

  const _DayView({
    required this.dayEvents,
    required this.day,
    required this.isProvider,
    required this.onPreviousDay,
    required this.onNextDay,
    required this.loading,
    required this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Dia anterior',
                onPressed: onPreviousDay,
                icon: const WorkinIcon(WorkinIcons.chevronEsquerda),
              ),
              Expanded(
                child: Text(
                  AppFormatters.date(day),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'Próximo dia',
                onPressed: onNextDay,
                icon: const WorkinIcon(WorkinIcons.chevronDireita),
              ),
            ],
          ),
        ),
        Expanded(child: _body()),
      ],
    );
  }

  Widget _body() {
    if (loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (error) {
      return Center(
        child: TextButton(
          onPressed: onRetry,
          child: const Text('Erro ao carregar. Tentar novamente'),
        ),
      );
    }
    if (dayEvents.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            WorkinIcon(
              WorkinIcons.agenda,
              size: 56,
              color: AppColors.border,
            ),
            SizedBox(height: 12),
            Text(
              'Nenhum serviço neste dia',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: dayEvents.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) =>
          ScheduleEventTile(event: dayEvents[i], isProvider: isProvider),
    );
  }
}

class _MonthView extends StatelessWidget {
  final DateTime month;
  final AsyncValue<Map<DateTime, List<ScheduleEvent>>> eventsByDayAsync;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<DateTime> onDayTap;

  const _MonthView({
    required this.month,
    required this.eventsByDayAsync,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onDayTap,
  });

  static const _weekLabels = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(month.year, month.month);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingEmptyDays = firstDay.weekday - 1;

    return eventsByDayAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
      error: (_, _) => const Center(child: Text('Erro ao carregar agenda')),
      data: (eventsByDay) => Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Mês anterior',
                  icon: const WorkinIcon(WorkinIcons.chevronEsquerda),
                  onPressed: onPreviousMonth,
                ),
                Expanded(
                  child: Text(
                    AppFormatters.monthYear(month).toUpperCase(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Próximo mês',
                  icon: const WorkinIcon(WorkinIcons.chevronDireita),
                  onPressed: onNextMonth,
                ),
              ],
            ),
          ),
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: _weekLabels
                  .map(
                    (label) => Expanded(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 0.82,
              ),
              itemCount: leadingEmptyDays + daysInMonth,
              itemBuilder: (_, index) {
                if (index < leadingEmptyDays) {
                  return const SizedBox.shrink();
                }
                final day = DateTime(
                  month.year,
                  month.month,
                  index - leadingEmptyDays + 1,
                );
                final dayEvents = eventsByDay[day] ?? const <ScheduleEvent>[];
                final hasBlocks = dayEvents.any((e) => e.isBlock);
                final orderCount = dayEvents.where((e) => !e.isBlock).length;
                final isToday = sameDay(day, DateTime.now());

                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onDayTap(day),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: isToday
                          ? AppColors.primary.withValues(alpha: 0.14)
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isToday ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${day.day}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: isToday
                                ? AppColors.primary
                                : AppColors.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        if (orderCount > 0)
                          _MonthBadge(
                            color: AppColors.primary,
                            label: '$orderCount OS',
                          ),
                        if (hasBlocks) ...[
                          const SizedBox(height: 3),
                          const _MonthBadge(
                            color: AppColors.textSecondary,
                            label: 'Bloq.',
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthBadge extends StatelessWidget {
  final Color color;
  final String label;

  const _MonthBadge({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _AddBlockSheet extends StatefulWidget {
  final DateTime initialDate;

  const _AddBlockSheet({required this.initialDate});

  @override
  State<_AddBlockSheet> createState() => _AddBlockSheetState();
}

class _AddBlockSheetState extends State<_AddBlockSheet> {
  late DateTime _date;
  TimeOfDay _start = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 12, minute: 0);
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _date = startOfDay(widget.initialDate);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 18, 20, bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Bloquear agenda',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: 'Fechar',
                icon: const WorkinIcon(WorkinIcons.fechar),
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _PickerTile(
            icon: WorkinIcons.agenda,
            label: 'Data',
            value: AppFormatters.date(_date),
            onTap: _saving ? null : _pickDate,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _PickerTile(
                  icon: WorkinIcons.relogio,
                  label: 'Início',
                  value: _start.format(context),
                  onTap: _saving ? null : () => _pickTime(isStart: true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PickerTile(
                  icon: WorkinIcons.relogio,
                  label: 'Fim',
                  value: _end.format(context),
                  onTap: _saving ? null : () => _pickTime(isStart: false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const WorkinIcon(WorkinIcons.bloqueado),
            label: Text(_saving ? 'Salvando...' : 'Criar bloqueio'),
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (picked != null) {
      setState(() => _date = startOfDay(picked));
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _start = picked;
        } else {
          _end = picked;
        }
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final start = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _start.hour,
      _start.minute,
    );
    final end = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _end.hour,
      _end.minute,
    );

    if (!end.isAfter(start)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('O fim deve ser depois do início.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await ApiClient.dio.post(
        '/schedule/blocks',
        data: {
          'inicio': AppFormatters.toApiDateTime(start),
          'fim': AppFormatters.toApiDateTime(end),
        },
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível criar o bloqueio.')),
      );
    }
  }
}

class _PickerTile extends StatelessWidget {
  final WorkinIcons icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  const _PickerTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            WorkinIcon(icon, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BlocksView extends ConsumerWidget {
  const _BlocksView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blocksAsync = ref.watch(blocksProvider);
    return blocksAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
      error: (_, _) => const Center(child: Text('Erro ao carregar bloqueios')),
      data: (blocks) {
        if (blocks.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                WorkinIcon(WorkinIcons.bloqueado, size: 56, color: AppColors.border),
                SizedBox(height: 12),
                Text(
                  'Nenhum bloqueio cadastrado',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                SizedBox(height: 4),
                Text(
                  'Use o + para bloquear períodos de indisponibilidade',
                  style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
                ),
              ],
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: blocks.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final b = blocks[i];
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const WorkinIcon(
                      WorkinIcons.bloqueado,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${AppFormatters.date(b.inicio)} — ${AppFormatters.date(b.fim)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          '${AppFormatters.time(b.inicio)} às ${AppFormatters.time(b.fim)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const WorkinIcon(
                      WorkinIcons.excluir,
                      color: AppColors.error,
                      size: 20,
                    ),
                    onPressed: () async {
                      try {
                        await ApiClient.dio.delete(
                          '/schedule/blocks/${Uri.encodeComponent(b.id)}',
                        );
                        ref.invalidate(blocksProvider);
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Não foi possível remover o bloqueio.',
                              ),
                            ),
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
