import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../models/schedule_event.dart';
import 'schedule_week_view.dart';

const _hourHeight = 80.0;
const _eventFontSize = 12.0;
const _eventLineHeight = 1.2;
const _eventVerticalPadding = 3.0;

double _alturaLinha(BuildContext context) =>
    (MediaQuery.textScalerOf(context).scale(_eventFontSize) * _eventLineHeight)
        .ceilToDouble();

class ScheduleTimeline extends StatefulWidget {
  final List<DateTime> days;
  final Map<DateTime, List<ScheduleEvent>> eventsByDay;
  final ValueChanged<ScheduleEvent> onEventTap;
  final ValueChanged<DateTime>? onAdd;
  final Future<void> Function() onRefresh;
  final DateTime? selectedWeekDay;
  final ValueChanged<DateTime>? onWeekDayTap;

  const ScheduleTimeline({
    super.key,
    required this.days,
    required this.eventsByDay,
    required this.onEventTap,
    required this.onRefresh,
    this.onAdd,
    this.selectedWeekDay,
    this.onWeekDayTap,
  });

  @override
  State<ScheduleTimeline> createState() => _ScheduleTimelineState();
}

class _ScheduleTimelineState extends State<ScheduleTimeline> {
  late final ScrollController _scroll;
  final _weekScroll = ScrollController();
  bool _posicionouSemana = false;

  @override
  void initState() {
    super.initState();
    final timed = widget.days
        .expand((day) => widget.eventsByDay[day] ?? const <ScheduleEvent>[])
        .where((event) => !event.diaInteiro);
    final firstHour = timed.fold<int>(8, (hour, event) {
      if (event.inicio.isBefore(widget.days.first)) return 0;
      return math.min(hour, event.inicio.hour);
    });
    _scroll = ScrollController(initialScrollOffset: firstHour * _hourHeight);
  }

  @override
  void didUpdateWidget(ScheduleTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.days.length != widget.days.length ||
        oldWidget.days.first != widget.days.first) {
      _posicionouSemana = false;
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _weekScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    final timeWidth = math.max(44.0, 6 + textScaler.scale(10) * 3.2);
    if (widget.days.length == 1) return _grade(timeWidth);

    return LayoutBuilder(
      builder: (context, constraints) {
        final larguraDia = math.max(
          148.0,
          textScaler.scale(_eventFontSize) * 12,
        );
        final larguraGrade = timeWidth + larguraDia * widget.days.length;
        if (larguraGrade <= constraints.maxWidth) return _grade(timeWidth);

        if (!_posicionouSemana) {
          _posicionouSemana = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !_weekScroll.hasClients) return;
            final dia = widget.days.indexOf(
              widget.selectedWeekDay ?? widget.days.first,
            );
            final posicao = dia > 0 ? larguraDia * dia : 0.0;
            _weekScroll.jumpTo(
              math.min(posicao, _weekScroll.position.maxScrollExtent),
            );
          });
        }

        return Scrollbar(
          controller: _weekScroll,
          thumbVisibility: true,
          scrollbarOrientation: ScrollbarOrientation.bottom,
          child: SingleChildScrollView(
            controller: _weekScroll,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: larguraGrade,
              height: constraints.maxHeight,
              child: _grade(timeWidth, semanaRolavel: true),
            ),
          ),
        );
      },
    );
  }

  Widget _grade(double timeWidth, {bool semanaRolavel = false}) {
    final singleDay = widget.days.length == 1;
    final hoje = DateTime.now();
    final allDay = [
      for (final day in widget.days)
        (widget.eventsByDay[day] ?? const <ScheduleEvent>[])
            .where((event) => event.diaInteiro)
            .toList(),
    ];
    return Column(
      children: [
        if (widget.onWeekDayTap case final onTap?) ...[
          _comMargemFixa(
            largura: timeWidth,
            rolar: semanaRolavel,
            grade: ScheduleWeekStrip(
              weekStart: widget.days.first,
              selectedDay: widget.selectedWeekDay ?? widget.days.first,
              eventsByDay: widget.eventsByDay,
              onDayTap: onTap,
              leadingWidth: timeWidth,
            ),
          ),
          const Divider(height: 1),
        ],
        if (allDay.any((events) => events.isNotEmpty)) ...[
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 110),
            child: SingleChildScrollView(
              child: Container(
                color: AppColors.surface,
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: timeWidth,
                      child: const Text(
                        'Dia inteiro',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    for (final events in allDay)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final event in events)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(2, 0, 2, 3),
                                child: _TimelineEvent(
                                  event: event,
                                  showRequestStatus: singleDay,
                                  onTap: () => widget.onEventTap(event),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const Divider(height: 1),
        ],
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: widget.onRefresh,
            child: SingleChildScrollView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              child: SizedBox(
                height: 24 * _hourHeight,
                child: _comMargemFixa(
                  largura: timeWidth,
                  rolar: semanaRolavel,
                  grade: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(width: timeWidth),
                      for (final day in widget.days)
                        Expanded(child: _dayColumn(day, hoje)),
                    ],
                  ),
                  margem: const _HourGutter(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _comMargemFixa({
    required double largura,
    required bool rolar,
    required Widget grade,
    Widget? margem,
  }) => Stack(
    children: [
      grade,
      Positioned.fill(
        child: AnimatedBuilder(
          animation: _weekScroll,
          builder: (_, child) => Transform.translate(
            offset: Offset(
              rolar && _weekScroll.hasClients ? _weekScroll.offset : 0,
              0,
            ),
            child: child,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: largura,
              height: double.infinity,
              child: ColoredBox(color: AppColors.surface, child: margem),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _dayColumn(DateTime day, DateTime hoje) {
    final tiles = _timelineTiles(
      day,
      widget.eventsByDay[day] ?? const [],
      minHeight: _alturaLinha(context) + _eventVerticalPadding * 2,
    );
    final isToday = sameDay(day, hoje);
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: widget.onAdd == null
                  ? null
                  : (details) {
                      final hour = (details.localPosition.dy / _hourHeight)
                          .floor()
                          .clamp(0, 23);
                      widget.onAdd!(
                        DateTime(day.year, day.month, day.day, hour),
                      );
                    },
              child: CustomPaint(
                painter: _DayGridPainter(isToday: isToday),
                size: Size(constraints.maxWidth, 24 * _hourHeight),
              ),
            ),
            for (final tile in tiles)
              Positioned(
                top: tile.start,
                height: tile.end - tile.start,
                left: tile.column * constraints.maxWidth / tile.columns + 1,
                width: math.max(0, constraints.maxWidth / tile.columns - 2),
                child: _TimelineEvent(
                  event: tile.event,
                  showTime: true,
                  onTap: tile.event.isBlock
                      ? null
                      : () => widget.onEventTap(tile.event),
                ),
              ),
            if (isToday) const _NowLine(),
          ],
        ),
      ),
    );
  }
}

class _HourGutter extends StatelessWidget {
  const _HourGutter();

  static const _labels = [
    '00:00',
    '01:00',
    '02:00',
    '03:00',
    '04:00',
    '05:00',
    '06:00',
    '07:00',
    '08:00',
    '09:00',
    '10:00',
    '11:00',
    '12:00',
    '13:00',
    '14:00',
    '15:00',
    '16:00',
    '17:00',
    '18:00',
    '19:00',
    '20:00',
    '21:00',
    '22:00',
    '23:00',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final label in _labels)
          SizedBox(
            height: _hourHeight,
            child: Padding(
              padding: const EdgeInsets.only(top: 4, right: 5),
              child: Align(
                alignment: Alignment.topRight,
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DayGridPainter extends CustomPainter {
  final bool isToday;

  const _DayGridPainter({required this.isToday});

  static final _todayFill = Paint()
    ..color = AppColors.primaryLight.withValues(alpha: 0.25);
  static final _surfaceFill = Paint()..color = AppColors.surface;
  static final _grid = Paint()
    ..color = AppColors.border
    ..strokeWidth = 1;
  static final _divider = Paint()
    ..color = AppColors.divider
    ..strokeWidth = 1;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, isToday ? _todayFill : _surfaceFill);
    canvas.drawLine(Offset.zero, Offset(0, size.height), _divider);
    for (var hour = 0; hour < 24; hour++) {
      final y = hour * _hourHeight;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), _grid);
    }
  }

  @override
  bool shouldRepaint(_DayGridPainter oldDelegate) =>
      oldDelegate.isToday != isToday;
}

class _NowLine extends StatefulWidget {
  const _NowLine();

  @override
  State<_NowLine> createState() => _NowLineState();
}

class _NowLineState extends State<_NowLine> {
  late final Timer _clock;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: (_now.hour + _now.minute / 60) * _hourHeight,
      left: 0,
      right: 0,
      child: const IgnorePointer(
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(dimension: 6),
            ),
            Expanded(
              child: ColoredBox(
                color: AppColors.primary,
                child: SizedBox(height: 2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineEvent extends StatelessWidget {
  final ScheduleEvent event;
  final bool showTime;
  final bool showRequestStatus;
  final VoidCallback? onTap;

  const _TimelineEvent({
    required this.event,
    this.showTime = false,
    this.showRequestStatus = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final detalhes = [
      if (showTime)
        '${AppFormatters.time(event.inicio)} – ${AppFormatters.time(event.fim)}',
      if (event.isRequest && (showTime || showRequestStatus))
        'Solicitação pendente',
    ];
    return Tooltip(
      message: [event.titulo, ...detalhes].join('\n'),
      child: Material(
        color: Color.alphaBlend(
          event.color.withValues(alpha: 0.13),
          AppColors.surface,
        ),
        borderRadius: BorderRadius.circular(5),
        child: InkWell(
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: event.color, width: 3)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Align(
              alignment: showTime ? Alignment.topLeft : Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  5,
                  _eventVerticalPadding,
                  4,
                  _eventVerticalPadding,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final linhas = constraints.hasBoundedHeight
                        ? (constraints.maxHeight / _alturaLinha(context))
                              .floor()
                              .clamp(1, 4)
                        : 4;
                    final detalhesVisiveis = detalhes
                        .take(math.max(0, linhas - 2))
                        .toList(growable: false);
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.titulo,
                          maxLines: math.min(
                            3,
                            linhas - detalhesVisiveis.length,
                          ),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: _eventFontSize,
                            height: _eventLineHeight,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        for (final detalhe in detalhesVisiveis)
                          Text(
                            detalhe,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                              height: _eventLineHeight,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimelineTile {
  final ScheduleEvent event;
  final double start;
  final double end;
  late int column;
  late int columns;

  _TimelineTile(this.event, this.start, this.end);
}

List<_TimelineTile> _timelineTiles(
  DateTime day,
  List<ScheduleEvent> events, {
  required double minHeight,
}) {
  final nextDay = addCalendarDays(day, 1);
  const height = 24 * _hourHeight;
  double position(DateTime instant) =>
      (instant.hour + instant.minute / 60 + instant.second / 3600) *
      _hourHeight;

  final tiles = <_TimelineTile>[];
  for (final event in events) {
    if (event.diaInteiro ||
        !eventsOverlap(event.inicio, event.fim, day, nextDay)) {
      continue;
    }
    final top = event.inicio.isBefore(day) ? 0.0 : position(event.inicio);
    final bottom = event.fim.isBefore(nextDay) ? position(event.fim) : height;
    final start = math.min(top, height - minHeight);
    tiles.add(
      _TimelineTile(
        event,
        start,
        math.min(height, math.max(start + minHeight, bottom)),
      ),
    );
  }
  tiles.sort((a, b) => a.start.compareTo(b.start));

  final ends = <double>[];
  var groupStart = 0;
  for (var i = 0; i < tiles.length; i++) {
    final tile = tiles[i];
    if (ends.isNotEmpty && ends.every((end) => end <= tile.start)) {
      for (var j = groupStart; j < i; j++) {
        tiles[j].columns = ends.length;
      }
      ends.clear();
      groupStart = i;
    }
    final freeColumn = ends.indexWhere((end) => end <= tile.start);
    tile.column = freeColumn == -1 ? ends.length : freeColumn;
    if (freeColumn == -1) {
      ends.add(tile.end);
    } else {
      ends[freeColumn] = tile.end;
    }
  }
  for (var i = groupStart; i < tiles.length; i++) {
    tiles[i].columns = ends.length;
  }
  return tiles;
}
