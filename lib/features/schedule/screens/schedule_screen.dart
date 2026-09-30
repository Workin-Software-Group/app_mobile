import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';

// ── Providers ──────────────────────────────────────────────────────────────

class ScheduleEvent {
  final String id;
  final String titulo;
  final String? clienteNome;
  final DateTime inicio;
  final DateTime fim;
  final String status; // CONFIRMADO | PENDENTE | BLOQUEADO | INDISPONIVEL

  const ScheduleEvent({
    required this.id,
    required this.titulo,
    this.clienteNome,
    required this.inicio,
    required this.fim,
    required this.status,
  });

  Color get color => switch (status) {
    'PENDENTE' => AppColors.warning,
    'BLOQUEADO' => AppColors.textSecondary,
    'INDISPONIVEL' => AppColors.surfaceVariant,
    _ => AppColors.primary, // CONFIRMADO
  };

  Color get textColor => switch (status) {
    'INDISPONIVEL' => AppColors.textTertiary,
    _ => AppColors.dark,
  };

  double get startHourFraction => inicio.hour + inicio.minute / 60.0;
  double get durationHours => fim.difference(inicio).inMinutes / 60.0;
  bool get isBlock => status == 'BLOQUEADO';
}

DateTime _startOfDay(DateTime date) =>
    DateTime(date.year, date.month, date.day);

DateTime _weekStartFor(DateTime date) {
  final day = _startOfDay(date);
  return day.subtract(Duration(days: day.weekday - 1));
}

DateTime _monthStartFor(DateTime date) => DateTime(date.year, date.month);

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _formatHours(num hours) => hours % 1 == 0
    ? '${hours.toStringAsFixed(0)}h'
    : '${hours.toStringAsFixed(1)}h';

AsyncValue<List<ScheduleEvent>> _combineEvents(
  AsyncValue<List<ScheduleEvent>> ordersAsync,
  AsyncValue<List<ScheduleEvent>> blocksAsync,
  DateTime start,
  DateTime endExclusive,
) {
  if (ordersAsync.hasError) {
    return AsyncValue.error(ordersAsync.error!, ordersAsync.stackTrace!);
  }
  if (blocksAsync.hasError) {
    return AsyncValue.error(blocksAsync.error!, blocksAsync.stackTrace!);
  }
  if (ordersAsync.isLoading || blocksAsync.isLoading) {
    return const AsyncValue.loading();
  }

  final events = [
    ...ordersAsync.value ?? const <ScheduleEvent>[],
    ...(blocksAsync.value ?? const <ScheduleEvent>[]).where(
      (e) => e.fim.isAfter(start) && e.inicio.isBefore(endExclusive),
    ),
  ]..sort((a, b) => a.inicio.compareTo(b.inicio));

  return AsyncValue.data(events);
}

final scheduleWeekProvider =
    FutureProvider.family<List<ScheduleEvent>, DateTime>((
      ref,
      weekStart,
    ) async {
      final weekEndExclusive = weekStart.add(const Duration(days: 7));
      final res = await ApiClient.dio.get(
        '/orders',
        queryParameters: {'status': 'AGENDADO,EM_ANDAMENTO', 'limit': 50},
      );
      final data = res.data['data'] ?? res.data;
      final list = data is Map ? data['orders'] ?? data['data'] ?? [] : data;

      return (list as List<dynamic>)
          .where((e) {
            final dt = e['data_agendada'] != null
                ? DateTime.tryParse(e['data_agendada'])
                : null;
            return dt != null &&
                !dt.isBefore(weekStart) &&
                dt.isBefore(weekEndExclusive);
          })
          .map((e) {
            final inicio = DateTime.parse(e['data_agendada']);
            final fim = e['data_fim'] != null
                ? DateTime.tryParse(e['data_fim']) ??
                      inicio.add(const Duration(hours: 1))
                : inicio.add(const Duration(hours: 1));
            return ScheduleEvent(
              id: e['id'] ?? '',
              titulo: e['servico_titulo'] ?? 'Serviço',
              clienteNome: e['cliente']?['nome'],
              inicio: inicio,
              fim: fim,
              status: e['status'] ?? 'CONFIRMADO',
            );
          })
          .toList();
    });

final scheduleMonthProvider =
    FutureProvider.family<List<ScheduleEvent>, DateTime>((
      ref,
      monthStart,
    ) async {
      final monthEndExclusive = DateTime(monthStart.year, monthStart.month + 1);
      final res = await ApiClient.dio.get(
        '/orders',
        queryParameters: {'status': 'AGENDADO,EM_ANDAMENTO', 'limit': 100},
      );
      final data = res.data['data'] ?? res.data;
      final list = data is Map ? data['orders'] ?? data['data'] ?? [] : data;

      return (list as List<dynamic>)
          .where((e) {
            final dt = e['data_agendada'] != null
                ? DateTime.tryParse(e['data_agendada'])
                : null;
            return dt != null &&
                !dt.isBefore(monthStart) &&
                dt.isBefore(monthEndExclusive);
          })
          .map((e) {
            final inicio = DateTime.parse(e['data_agendada']);
            final fim = e['data_fim'] != null
                ? DateTime.tryParse(e['data_fim']) ??
                      inicio.add(const Duration(hours: 1))
                : inicio.add(const Duration(hours: 1));
            return ScheduleEvent(
              id: e['id'] ?? '',
              titulo: e['servico_titulo'] ?? 'Serviço',
              clienteNome: e['cliente']?['nome'],
              inicio: inicio,
              fim: fim,
              status: e['status'] ?? 'CONFIRMADO',
            );
          })
          .toList();
    });

final blocksProvider = FutureProvider<List<ScheduleEvent>>((ref) async {
  final res = await ApiClient.dio.get('/schedule/blocks');
  final data = res.data['data'] ?? res.data;
  final list = data is Map ? data['blocks'] ?? data['data'] ?? [] : data;
  return (list as List<dynamic>).map((e) {
    final inicio = DateTime.parse(e['inicio']);
    final fim = DateTime.parse(e['fim']);
    return ScheduleEvent(
      id: e['id'] ?? '',
      titulo: 'BLOQUEADO',
      inicio: inicio,
      fim: fim,
      status: 'BLOQUEADO',
    );
  }).toList();
});

// ── Tela principal ──────────────────────────────────────────────────────────

class ScheduleScreen extends ConsumerStatefulWidget {
  final bool isProvider;

  const ScheduleScreen({super.key, this.isProvider = true});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  late DateTime _weekStart;
  late DateTime _month;
  int _selectedDay = 0; // índice no da semana
  static const _providerTabs = ['Dia', 'Semana', 'Mês', 'Bloqueios'];
  static const _clientTabs = ['Dia', 'Semana', 'Mês'];

  @override
  void initState() {
    super.initState();
    final tabs = widget.isProvider ? _providerTabs : _clientTabs;
    _tab = TabController(length: tabs.length, vsync: this, initialIndex: 1)
      ..addListener(() => setState(() {}));
    final now = DateTime.now();
    _weekStart = _weekStartFor(now); // segunda 00:00
    _month = _monthStartFor(now);
    _selectedDay = now.weekday - 1; // 0=seg
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final weekOrdersAsync = ref.watch(scheduleWeekProvider(_weekStart));
    final monthStart = _month;
    final monthOrdersAsync = ref.watch(scheduleMonthProvider(monthStart));
    final blocksAsync = widget.isProvider
        ? ref.watch(blocksProvider)
        : const AsyncValue<List<ScheduleEvent>>.data(<ScheduleEvent>[]);
    final weekAsync = _combineEvents(
      weekOrdersAsync,
      blocksAsync,
      _weekStart,
      _weekStart.add(const Duration(days: 7)),
    );
    final monthAsync = _combineEvents(
      monthOrdersAsync,
      blocksAsync,
      monthStart,
      DateTime(monthStart.year, monthStart.month + 1),
    );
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
              'Semana: ${_weekStart.day}-${_weekStart.add(const Duration(days: 6)).day} ${_monthAbbr(_weekStart.month)}',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          if (_tab.index != 0 && _tab.index != 2) ...[
            IconButton(
              tooltip: 'Semana anterior',
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: () => _goToWeek(
                _weekStart.subtract(const Duration(days: 7)),
              ),
            ),
            IconButton(
              tooltip: 'Proxima semana',
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: () =>
                  _goToWeek(_weekStart.add(const Duration(days: 7))),
            ),
          ],
          if (widget.isProvider)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: GestureDetector(
                onTap: _showAddBlock,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: AppColors.dark,
                    size: 22,
                  ),
                ),
              ),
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
      body: TabBarView(
        controller: _tab,
        children: [
          _DayView(
            events: weekAsync.when(
              data: (e) => e,
              loading: () => [],
              error: (_, _) => [],
            ),
            day: _weekStart.add(Duration(days: _selectedDay)),
            isProvider: widget.isProvider,
          ),
          _WeekView(
            weekStart: _weekStart,
            selectedDay: _selectedDay,
            onDayTap: (i) {
              setState(() => _selectedDay = i);
              _tab.animateTo(0);
            },
            eventsAsync: weekAsync,
            isProvider: widget.isProvider,
          ),
          _MonthView(
            month: monthStart,
            eventsAsync: monthAsync,
            onPreviousMonth: () => _goToMonth(
              DateTime(monthStart.year, monthStart.month - 1),
            ),
            onNextMonth: () => _goToMonth(
              DateTime(monthStart.year, monthStart.month + 1),
            ),
            onDayTap: (day) {
              setState(() {
                _weekStart = _weekStartFor(day);
                _selectedDay = day.weekday - 1;
                _month = _monthStartFor(day);
              });
              _tab.animateTo(0);
            },
          ),
          if (widget.isProvider) _BlocksView(),
        ],
      ),
    );
  }

  void _goToWeek(DateTime weekStart) => setState(() {
    _weekStart = weekStart;
    _month = _monthStartFor(weekStart.add(Duration(days: _selectedDay)));
  });

  void _goToMonth(DateTime month) => setState(() {
    _month = month;
    _weekStart = _weekStartFor(month);
    _selectedDay = month.weekday - 1; // dia 1 do mês
  });

  void _showAddBlock() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AddBlockSheet(
        initialDate: _weekStart.add(Duration(days: _selectedDay)),
      ),
    );
    if (created == true) {
      ref.invalidate(blocksProvider);
    }
  }

  String _monthAbbr(int m) => [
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

// ── View semanal ─────────────────────────────────────────────────────────
class _WeekView extends StatelessWidget {
  final DateTime weekStart;
  final int selectedDay;
  final void Function(int) onDayTap;
  final AsyncValue<List<ScheduleEvent>> eventsAsync;
  final bool isProvider;

  const _WeekView({
    required this.weekStart,
    required this.selectedDay,
    required this.onDayTap,
    required this.eventsAsync,
    required this.isProvider,
  });

  static const _dayLabels = ['SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB', 'DOM'];
  static const _startHour = 8;
  static const _endHour = 20;
  static const _hourHeight = 60.0;

  @override
  Widget build(BuildContext context) {
    final events = eventsAsync.when(
      data: (e) => e,
      loading: () => <ScheduleEvent>[],
      error: (_, _) => <ScheduleEvent>[],
    );

    return Column(
      children: [
        // ── Legend ─────────────────────────────────────────
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: const Row(
            children: [
              _LegendDot(color: AppColors.primary, label: 'Confirmado'),
              SizedBox(width: 16),
              _LegendDot(color: AppColors.warning, label: 'Pendente'),
              SizedBox(width: 16),
              _LegendDot(color: AppColors.textSecondary, label: 'Bloqueado'),
            ],
          ),
        ),

        // ── Day tabs ───────────────────────────────────────
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: List.generate(7, (i) {
              final day = weekStart.add(Duration(days: i));
              final isSel = i == selectedDay;
              final isToday = _sameDay(day, DateTime.now());
              return Expanded(
                child: GestureDetector(
                  onTap: () => onDayTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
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
                        // Dot indicator if has events
                        const SizedBox(height: 2),
                        if (events.any((e) => _sameDay(e.inicio, day)))
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: isSel ? AppColors.dark : AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          )
                        else
                          const SizedBox(height: 5),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const Divider(height: 1),

        // ── Timeline ──────────────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            child: SizedBox(
              height: (_endHour - _startHour) * _hourHeight + 20,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hour labels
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
                  // 7 day columns
                  ...List.generate(7, (dayIdx) {
                    final day = weekStart.add(Duration(days: dayIdx));
                    final dayEvents = events
                        .where((e) => _sameDay(e.inicio, day))
                        .toList();
                    return Expanded(
                      child: Stack(
                        children: [
                          // Hour grid lines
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
                          // Events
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
                              child: GestureDetector(
                                onTap: event.isBlock
                                    ? null
                                    : () => context.push(
                                        '${isProvider ? '/provider' : '/client'}/orders/${Uri.encodeComponent(event.id)}',
                                      ),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: event.color,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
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

        // ── Footer stats ───────────────────────────────────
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
                value: eventsAsync.when(
                  data: (e) => '${e.length}',
                  loading: () => '—',
                  error: (_, _) => '—',
                ),
              ),
              const _StatDivider(),
              _StatBox(
                label: 'HORAS OCUPADAS',
                value: eventsAsync.when(
                  data: (e) => _formatHours(
                    e.fold<double>(0, (sum, item) => sum + item.durationHours),
                  ),
                  loading: () => '—',
                  error: (_, _) => '—',
                ),
              ),
              const _StatDivider(),
              _StatBox(
                label: 'HORAS LIVRES',
                value: eventsAsync.when(
                  data: (e) {
                    final occupied = e.fold<double>(
                      0,
                      (sum, item) => sum + item.durationHours,
                    );
                    return _formatHours((84 - occupied).clamp(0, 84));
                  },
                  loading: () => 'â€”',
                  error: (_, _) => 'â€”',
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

// ── Day view ───────────────────────────────────────────────────────────────
class _DayView extends StatelessWidget {
  final List<ScheduleEvent> events;
  final DateTime day;
  final bool isProvider;

  const _DayView({
    required this.events,
    required this.day,
    required this.isProvider,
  });

  @override
  Widget build(BuildContext context) {
    final dayEvents = events.where((e) => _sameDay(e.inicio, day)).toList()
      ..sort((a, b) => a.inicio.compareTo(b.inicio));

    if (dayEvents.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_today_outlined,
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
      itemBuilder: (_, i) {
        final e = dayEvents[i];
        return GestureDetector(
          onTap: e.isBlock
              ? null
              : () => context.push(
                  '${isProvider ? '/provider' : '/client'}/orders/${Uri.encodeComponent(e.id)}',
                ),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border(
                top: const BorderSide(color: AppColors.border),
                right: const BorderSide(color: AppColors.border),
                bottom: const BorderSide(color: AppColors.border),
                left: BorderSide(color: e.color, width: 4),
              ),
            ),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppFormatters.time(e.inicio),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${e.durationHours.toStringAsFixed(0)}h',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.titulo,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      if (e.clienteNome != null)
                        Text(
                          e.clienteNome!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                if (!e.isBlock)
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textTertiary,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ── Bloqueios ──────────────────────────────────────────────────────────────
class _MonthView extends StatelessWidget {
  final DateTime month;
  final AsyncValue<List<ScheduleEvent>> eventsAsync;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<DateTime> onDayTap;

  const _MonthView({
    required this.month,
    required this.eventsAsync,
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

    return eventsAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
      error: (_, _) => const Center(child: Text('Erro ao carregar agenda')),
      data: (events) => Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Mes anterior',
                  icon: const Icon(Icons.chevron_left_rounded),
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
                  tooltip: 'Proximo mes',
                  icon: const Icon(Icons.chevron_right_rounded),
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
                final dayEvents = events.where((e) => _sameDay(e.inicio, day));
                final hasBlocks = dayEvents.any((e) => e.isBlock);
                final orderCount = dayEvents.where((e) => !e.isBlock).length;
                final isToday = _sameDay(day, DateTime.now());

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
    _date = _startOfDay(widget.initialDate);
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
                icon: const Icon(Icons.close_rounded),
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _PickerTile(
            icon: Icons.calendar_today_outlined,
            label: 'Data',
            value: AppFormatters.date(_date),
            onTap: _saving ? null : _pickDate,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _PickerTile(
                  icon: Icons.schedule_outlined,
                  label: 'Inicio',
                  value: _start.format(context),
                  onTap: _saving ? null : () => _pickTime(isStart: true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PickerTile(
                  icon: Icons.schedule_outlined,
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
                : const Icon(Icons.block_rounded),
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
      setState(() => _date = _startOfDay(picked));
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
        const SnackBar(content: Text('O fim deve ser depois do inicio.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await ApiClient.dio.post(
        '/schedule/blocks',
        data: {'inicio': start.toIso8601String(), 'fim': end.toIso8601String()},
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nao foi possivel criar o bloqueio.')),
      );
    }
  }
}

class _PickerTile extends StatelessWidget {
  final IconData icon;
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
            Icon(icon, size: 18, color: AppColors.textSecondary),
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
                Icon(Icons.block_outlined, size: 56, color: AppColors.border),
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
                    child: const Icon(
                      Icons.block_rounded,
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
                    icon: const Icon(
                      Icons.delete_outline_rounded,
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
                                'Nao foi possivel remover o bloqueio.',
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
