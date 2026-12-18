import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/router/route_observers.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/navegacao.dart';
import '../../../core/widgets/workin_icon.dart';
import '../../requests/widgets/solicitacoes_widgets.dart';
import '../models/schedule_event.dart';
import '../providers/schedule_provider.dart';
import '../widgets/add_block_sheet.dart';
import '../widgets/agendar_servico_sheet.dart';
import '../widgets/personal_event_sheet.dart';
import '../widgets/schedule_blocks_view.dart';
import '../widgets/schedule_day_view.dart';
import '../widgets/schedule_month_view.dart';
import '../widgets/schedule_refresh_errors.dart';
import '../widgets/schedule_sheet.dart';
import '../widgets/schedule_week_view.dart';

enum _AcaoAgenda { compromisso, servico, solicitacao, bloqueio }

class ScheduleScreen extends ConsumerStatefulWidget {
  final bool isProvider;
  final DateTime? initialDate;

  const ScheduleScreen({super.key, this.isProvider = true, this.initialDate});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen>
    with SingleTickerProviderStateMixin, RouteAware, WidgetsBindingObserver {
  static final _fmtDia = DateFormat('EEE, d MMM yyyy', 'pt_BR');
  static final _fmtMesCurto = DateFormat('d MMM', 'pt_BR');
  static final _fmtDiaAno = DateFormat('d MMM yyyy', 'pt_BR');

  late final TabController _tab;
  late final List<String> _tabs;
  late final List<Widget> _abas;
  late final List<(TipoAgenda, String)> _tipos;
  late final ValueNotifier<TipoAgenda> _tipo;
  late final ValueNotifier<DateTime> _selectedDate;
  late final Listenable _barraData;
  late final Listenable _conteudoData;
  ModalRoute<void>? _route;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabs = [
      'Dia',
      'Semana',
      'Mês',
      if (widget.isProvider) 'Bloqueios',
    ];
    _abas = [for (final nome in _tabs) Tab(text: nome)];
    _tab = TabController(length: _tabs.length, vsync: this);
    _tipos = [
      (TipoAgenda.todos, 'Todos'),
      (TipoAgenda.servico, 'Serviço'),
      (TipoAgenda.pessoal, 'Pessoal'),
      if (!widget.isProvider) (TipoAgenda.solicitacao, 'Solicitação'),
    ];
    _tipo = ValueNotifier(TipoAgenda.todos);
    _selectedDate = ValueNotifier(
      startOfDay(widget.initialDate ?? DateTime.now()),
    );
    _barraData = Listenable.merge([_tab, _selectedDate]);
    _conteudoData = Listenable.merge([_selectedDate, _tipo]);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshSchedule());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null && route != _route) {
      appRouteObserver.unsubscribe(this);
      _route = route;
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    _tipo.dispose();
    _selectedDate.dispose();
    _tab.dispose();
    super.dispose();
  }

  @override
  void didPopNext() => _refreshSchedule();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshSchedule();
  }

  Future<void> _refreshSchedule() async {
    if (!mounted) return;
    try {
      await refreshScheduleData(ref, isProvider: widget.isProvider);
    } catch (_) {
      // Os providers expõem a falha na agenda e no aviso de atualização.
    }
  }

  DateTime get _dia => _selectedDate.value;
  DateTime get _weekStart => weekStartFor(_dia);
  DateTime get _monthStart => monthStartFor(_dia);

  @override
  Widget build(BuildContext context) {
    listenScheduleRefreshErrors(ref, context, isProvider: widget.isProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(
          onPressed: () => voltar(
            context,
            fallback: widget.isProvider ? '/provider' : '/client',
          ),
        ),
        title: const Text('Agenda'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48 + kTextTabBarHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 8, 4),
                child: SizedBox(
                  height: 48,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      ValueListenableBuilder<TipoAgenda>(
                        valueListenable: _tipo,
                        builder: (_, tipo, _) => PilulasFiltro<TipoAgenda>(
                          opcoes: _tipos,
                          selecionada: tipo,
                          compacto: true,
                          selectedColor: AppColors.dark,
                          onSelecionar: (valor) => _tipo.value = valor,
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ValueListenableBuilder<DateTime>(
                          valueListenable: _selectedDate,
                          builder: (_, date, _) => _BotaoHoje(
                            ativo: sameDay(date, DateTime.now()),
                            onPressed: _irParaHoje,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              TabBar(
                controller: _tab,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                indicatorColor: AppColors.primary,
                tabs: _abas,
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'schedule-add',
        tooltip: 'Adicionar à agenda',
        onPressed: _showAddMenu,
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.dark,
        child: const WorkinIcon(WorkinIcons.mais),
      ),
      body: Column(
        children: [
          ListenableBuilder(
            listenable: _barraData,
            builder: (_, _) =>
                _tab.index == 3 ? const SizedBox.shrink() : _dateBar(),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: _conteudoData,
              builder: (_, _) => _AgendaPaginas(
                isProvider: widget.isProvider,
                selectedDate: _dia,
                tipo: _tipo.value,
                tab: _tab,
                onEventTap: _openEvent,
                onRefresh: _refreshSchedule,
                onSetDate: _setDate,
                onOpenDay: _openDay,
                onAdd: _onAdd,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateBar() {
    final end = addCalendarDays(_weekStart, 6);
    final label = switch (_tab.index) {
      0 => _fmtDia.format(_dia),
      1 => '${_fmtMesCurto.format(_weekStart)} – ${_fmtDiaAno.format(end)}',
      _ => AppFormatters.monthYear(_monthStart),
    };
    return ColoredBox(
      color: AppColors.surface,
      child: Row(
        children: [
          IconButton(
            tooltip: 'Período anterior',
            icon: const WorkinIcon(WorkinIcons.chevronEsquerda),
            onPressed: () => _move(-1),
          ),
          Expanded(
            child: TextButton(
              onPressed: _pickDate,
              child: Text(label, textAlign: TextAlign.center),
            ),
          ),
          IconButton(
            tooltip: 'Próximo período',
            icon: const WorkinIcon(WorkinIcons.chevronDireita),
            onPressed: () => _move(1),
          ),
        ],
      ),
    );
  }

  void _setDate(DateTime date) {
    final next = startOfDay(date);
    if (sameDay(_dia, next)) return;
    _selectedDate.value = next;
  }

  void _onAdd(DateTime inicio) {
    if (widget.isProvider) {
      _openEventEditor(inicio);
    } else {
      _showAddMenu(horario: inicio);
    }
  }

  void _irParaHoje() => _openDay(DateTime.now());

  void _openDay(DateTime date) {
    _setDate(date);
    _tab.animateTo(0);
  }

  void _move(int step) {
    _setDate(switch (_tab.index) {
      0 => addCalendarDays(_dia, step),
      1 => addCalendarDays(_dia, step * 7),
      _ => DateTime(_monthStart.year, _monthStart.month + step),
    });
  }

  Future<void> _pickDate() async {
    final primeiroDia = DateTime(1900);
    final ultimoDia = DateTime(2200, 12, 31);
    final date = await showDatePicker(
      context: context,
      initialDate: _dia,
      firstDate: _dia.isBefore(primeiroDia) ? _dia : primeiroDia,
      lastDate: _dia.isAfter(ultimoDia) ? _dia : ultimoDia,
      helpText: 'Ir para data',
      cancelText: 'Cancelar',
      confirmText: 'Abrir',
    );
    if (mounted && date != null) _setDate(date);
  }

  void _openEvent(ScheduleEvent event) {
    if (event.isPersonal) {
      showPersonalEventDetails(context, event, isProvider: widget.isProvider);
    } else if (event.isRequest) {
      context.push('/client/requests/${Uri.encodeComponent(event.id)}');
    } else if (!event.isBlock) {
      context.push(
        '${widget.isProvider ? '/provider' : '/client'}/orders/${Uri.encodeComponent(event.id)}',
      );
    }
  }

  Future<void> _openEventEditor(DateTime inicio) async {
    final criado = await showPersonalEventEditor(
      context,
      inicio: inicio,
      isProvider: widget.isProvider,
    );
    if (mounted && criado != null) {
      _openDay(criado);
    }
  }

  Future<void> _showAddMenu({DateTime? horario}) async {
    final dia = startOfDay(horario ?? _dia);
    final action = await showScheduleSheet<_AcaoAgenda>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const WorkinIcon(
                WorkinIcons.anotacao,
                color: AppColors.success,
              ),
              title: const Text('Novo compromisso'),
              onTap: () => Navigator.pop(ctx, _AcaoAgenda.compromisso),
            ),
            if (widget.isProvider)
              ListTile(
                leading: const WorkinIcon(WorkinIcons.agendaConfirmada),
                title: const Text('Agendar serviço (OS paga)'),
                onTap: () => Navigator.pop(ctx, _AcaoAgenda.servico),
              ),
            ListTile(
              leading: const WorkinIcon(WorkinIcons.documento),
              title: Text(
                widget.isProvider
                    ? 'Agendar a partir de solicitação'
                    : 'Nova solicitação',
              ),
              enabled:
                  widget.isProvider ||
                  !dia.isBefore(startOfDay(DateTime.now())),
              onTap: () => Navigator.pop(ctx, _AcaoAgenda.solicitacao),
            ),
            if (widget.isProvider)
              ListTile(
                leading: const WorkinIcon(WorkinIcons.bloqueado),
                title: const Text('Bloquear horário'),
                onTap: () => Navigator.pop(ctx, _AcaoAgenda.bloqueio),
              ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;

    switch (action) {
      case _AcaoAgenda.compromisso:
        final hoje = DateTime.now();
        final inicio = sameDay(hoje, _dia)
            ? DateTime(
                hoje.year,
                hoje.month,
                hoje.day,
                hoje.hour,
                (hoje.minute ~/ 30 + 1) * 30,
              )
            : DateTime(
                _dia.year,
                _dia.month,
                _dia.day,
                9,
              );
        await _openEventEditor(horario ?? inicio);
      case _AcaoAgenda.servico:
        await showAgendarServicoSheet(context, initialDate: _dia);
      case _AcaoAgenda.solicitacao:
        if (widget.isProvider) {
          context.go('/provider/requests');
        } else {
          final criado = await context.push<DateTime>(
            Uri(
              path: '/create-request',
              queryParameters: {
                'dataAtendimento': DateFormat('yyyy-MM-dd').format(dia),
                if (horario != null)
                  'horaAtendimento': DateFormat('HH:mm').format(horario),
              },
            ).toString(),
          );
          if (mounted && criado != null) _openDay(criado);
        }
      case _AcaoAgenda.bloqueio:
        final created = await showScheduleSheet<bool>(
          context: context,
          isScrollControlled: true,
          builder: (_) => AddBlockSheet(initialDate: _dia),
        );
        if (mounted && created == true) invalidateSchedule(ref);
    }
  }
}

class _AgendaPaginas extends ConsumerWidget {
  const _AgendaPaginas({
    required this.isProvider,
    required this.selectedDate,
    required this.tipo,
    required this.tab,
    required this.onEventTap,
    required this.onRefresh,
    required this.onSetDate,
    required this.onOpenDay,
    required this.onAdd,
  });

  final bool isProvider;
  final DateTime selectedDate;
  final TipoAgenda tipo;
  final TabController tab;
  final ValueChanged<ScheduleEvent> onEventTap;
  final Future<void> Function() onRefresh;
  final ValueChanged<DateTime> onSetDate;
  final ValueChanged<DateTime> onOpenDay;
  final ValueChanged<DateTime> onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekStart = weekStartFor(selectedDate);
    final week = (
      start: weekStart,
      end: addCalendarDays(weekStart, 7),
      isProvider: isProvider,
    );
    final monthStart = monthStartFor(selectedDate);
    final monthEnd = DateTime(monthStart.year, monthStart.month + 1, 0);
    final month = (
      start: weekStartFor(monthStart),
      end: addCalendarDays(weekStartFor(monthEnd), 7),
      isProvider: isProvider,
    );
    final weekAsync = ref.watch(scheduleByDayProvider(week)).whenData(
      (events) => filtrarAgendaPorTipo(events, tipo),
    );
    final monthAsync = ref.watch(scheduleByDayProvider(month)).whenData(
      (events) => filtrarAgendaPorTipo(events, tipo),
    );
    return TabBarView(
      controller: tab,
      children: [
        _timeline(weekAsync, [selectedDate], weekStart),
        _timeline(weekAsync, [
          for (var i = 0; i < 7; i++) addCalendarDays(weekStart, i),
        ], weekStart),
        _quandoCarregar(
          monthAsync,
          (events) => ScheduleMonthView(
            selectedDay: selectedDate,
            eventsByDay: events,
            onDayTap: onOpenDay,
            onRefresh: onRefresh,
          ),
        ),
        if (isProvider) ScheduleBlocksView(onRefresh: onRefresh),
      ],
    );
  }

  Widget _timeline(
    AsyncValue<Map<DateTime, List<ScheduleEvent>>> async,
    List<DateTime> days,
    DateTime weekStart,
  ) {
    final isWeek = days.length > 1;
    return Column(
      children: [
        if (!isWeek) ...[
          ScheduleWeekStrip(
            weekStart: weekStart,
            selectedDay: selectedDate,
            eventsByDay: async.valueOrNull ?? const {},
            onDayTap: onSetDate,
            leadingWidth: 0,
          ),
          const Divider(height: 1),
        ],
        Expanded(
          child: _quandoCarregar(
            async,
            (events) => ScheduleTimeline(
              days: days,
              eventsByDay: events,
              onEventTap: onEventTap,
              onRefresh: onRefresh,
              selectedWeekDay: isWeek ? selectedDate : null,
              onWeekDayTap: isWeek ? onOpenDay : null,
              onAdd: onAdd,
            ),
          ),
        ),
      ],
    );
  }

  Widget _quandoCarregar(
    AsyncValue<Map<DateTime, List<ScheduleEvent>>> async,
    Widget Function(Map<DateTime, List<ScheduleEvent>>) builder,
  ) => async.when(
    loading: () => const Center(child: CircularProgressIndicator()),
    error: (_, _) => Center(
      child: TextButton(
        onPressed: onRefresh,
        child: const Text('Tentar carregar a agenda novamente'),
      ),
    ),
    data: builder,
  );
}

class _BotaoHoje extends StatelessWidget {
  final bool ativo;
  final VoidCallback onPressed;

  const _BotaoHoje({required this.ativo, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: ativo,
      label: ativo ? 'Agenda em hoje' : 'Ir para hoje',
      child: Tooltip(
        message: ativo ? 'Você já está em hoje' : 'Ir para hoje',
        child: Material(
          color: AppColors.primary,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: const SizedBox.square(
              dimension: 48,
              child: Center(
                child: Text(
                  'Hoje',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.dark,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
