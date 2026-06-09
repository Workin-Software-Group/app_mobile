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
}

final scheduleWeekProvider =
    FutureProvider.family<List<ScheduleEvent>, DateTime>((
      ref,
      weekStart,
    ) async {
      final weekEnd = weekStart.add(const Duration(days: 6));
      final res = await ApiClient.dio.get(
        '/orders',
        queryParameters: {'status': 'AGENDADO,EM_ANDAMENTO', 'limit': 50},
      );
      final data = res.data['data'] ?? res.data;
      final list = data['orders'] ?? data;

      return (list as List<dynamic>)
          .where((e) {
            final dt = e['data_agendada'] != null
                ? DateTime.tryParse(e['data_agendada'])
                : null;
            return dt != null &&
                !dt.isBefore(weekStart) &&
                !dt.isAfter(weekEnd);
          })
          .map((e) {
            final inicio = DateTime.parse(e['data_agendada']);
            return ScheduleEvent(
              id: e['id'] ?? '',
              titulo: e['servico_titulo'] ?? 'Serviço',
              clienteNome: e['cliente']?['nome'],
              inicio: inicio,
              fim: inicio.add(const Duration(hours: 1)),
              status: e['status'] ?? 'CONFIRMADO',
            );
          })
          .toList();
    });

final blocksProvider = FutureProvider<List<ScheduleEvent>>((ref) async {
  final res = await ApiClient.dio.get('/schedule/blocks');
  final data = res.data['data'] ?? res.data;
  final list = data['blocks'] ?? data;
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
  int _selectedDay = 0; // índice no da semana
  static const _providerTabs = ['Dia', 'Semana', 'Mês', 'Bloqueios'];
  static const _clientTabs = ['Dia', 'Semana', 'Mês'];

  @override
  void initState() {
    super.initState();
    final tabs = widget.isProvider ? _providerTabs : _clientTabs;
    _tab = TabController(length: tabs.length, vsync: this, initialIndex: 1);
    final now = DateTime.now();
    _weekStart = now.subtract(Duration(days: now.weekday - 1)); // segunda
    _selectedDay = now.weekday - 1; // 0=seg
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final weekAsync = ref.watch(scheduleWeekProvider(_weekStart));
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
          if (widget.isProvider)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: GestureDetector(
                onTap: _addBlock,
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
          _MonthPlaceholder(),
          if (widget.isProvider) _BlocksView(),
        ],
      ),
    );
  }

  void _addBlock() async {
    // Navegação para tela de bloqueio
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bloqueio de agenda: em breve!')),
    );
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
              final isToday =
                  day.day == DateTime.now().day &&
                  day.month == DateTime.now().month;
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
                        if (events.any((e) => e.inicio.day == day.day))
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
                        .where(
                          (e) =>
                              e.inicio.day == day.day &&
                              e.inicio.month == day.month,
                        )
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
                                onTap: () => context.push(
                                  '${isProvider ? '/provider' : '/client'}/orders/${event.id}',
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
                  data: (e) => '${e.length * 1}h',
                  loading: () => '—',
                  error: (_, _) => '—',
                ),
              ),
              const _StatDivider(),
              const _StatBox(label: 'HORAS LIVRES', value: '33h'),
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

  const _DayView({required this.events, required this.day});

  @override
  Widget build(BuildContext context) {
    final dayEvents = events.where((e) => e.inicio.day == day.day).toList()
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
        return Container(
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
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Month placeholder ──────────────────────────────────────────────────────
class _MonthPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.calendar_month_outlined,
            size: 64,
            color: AppColors.border,
          ),
          SizedBox(height: 12),
          Text(
            'Visão mensal em breve',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

// ── Bloqueios ──────────────────────────────────────────────────────────────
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
                      await ApiClient.dio.delete('/schedule/blocks/${b.id}');
                      ref.invalidate(blocksProvider);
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
