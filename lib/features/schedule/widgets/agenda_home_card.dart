import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/home_notice.dart';
import '../../../core/widgets/workin_icon.dart';
import '../models/schedule_event.dart';
import '../providers/schedule_provider.dart';
import 'agendar_servico_sheet.dart';
import 'personal_event_sheet.dart';
import 'schedule_event_tile.dart';
import 'schedule_refresh_errors.dart';
import 'schedule_sheet.dart';
import 'schedule_week_view.dart';

class AgendaHomeCard extends ConsumerStatefulWidget {
  const AgendaHomeCard({super.key});

  @override
  ConsumerState<AgendaHomeCard> createState() => _AgendaHomeCardState();
}

class _AgendaHomeCardState extends ConsumerState<AgendaHomeCard> {
  late final ValueNotifier<DateTime> _selected;

  @override
  void initState() {
    super.initState();
    _selected = ValueNotifier(startOfDay(DateTime.now()));
  }

  @override
  void dispose() {
    _selected.dispose();
    super.dispose();
  }

  void _selecionarDia(DateTime dia) {
    final next = startOfDay(dia);
    if (sameDay(_selected.value, next)) return;
    _selected.value = next;
  }

  Future<void> _novoCompromisso() async {
    final agora = DateTime.now();
    final selected = _selected.value;
    final inicio = sameDay(selected, agora)
        ? DateTime(
            agora.year,
            agora.month,
            agora.day,
            agora.hour,
            (agora.minute ~/ 30 + 1) * 30,
          )
        : DateTime(selected.year, selected.month, selected.day, 9);
    final criado = await showPersonalEventEditor(context, inicio: inicio);
    if (mounted && criado != null) _selecionarDia(criado);
  }

  @override
  Widget build(BuildContext context) {
    listenScheduleRefreshErrors(ref, context, isProvider: true);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
        ValueListenableBuilder<DateTime>(
          valueListenable: _selected,
          builder: (_, selected, _) => _AgendaHomeConteudo(
            selected: selected,
            onSelecionarDia: _selecionarDia,
            onNovoCompromisso: _novoCompromisso,
          ),
        ),
      ],
    );
  }
}

class _AgendaHomeConteudo extends ConsumerWidget {
  const _AgendaHomeConteudo({
    required this.selected,
    required this.onSelecionarDia,
    required this.onNovoCompromisso,
  });

  static const _limiteResumo = 3;

  final DateTime selected;
  final ValueChanged<DateTime> onSelecionarDia;
  final VoidCallback onNovoCompromisso;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekStart = weekStartFor(selected);
    final range = (
      start: weekStart,
      end: addCalendarDays(weekStart, 7),
      isProvider: true,
    );
    final eventsAsync = ref.watch(scheduleByDayProvider(range));
    final orders = ref.watch(
      scheduleOrdersProvider(true).select((async) => async.valueOrNull),
    );
    final eventsByDay =
        eventsAsync.valueOrNull ?? const <DateTime, List<ScheduleEvent>>{};
    final dayEvents = eventsByDay[selected] ?? const <ScheduleEvent>[];
    final agora = DateTime.now();
    final eventosDoDia = _ordemDoDia(dayEvents);
    final hoje = sameDay(selected, agora);
    final prioritarios = hoje
        ? eventosDoDia
              .where((event) => event.diaInteiro || event.fim.isAfter(agora))
              .followedBy(
                eventosDoDia.where(
                  (event) => !event.diaInteiro && !event.fim.isAfter(agora),
                ),
              )
        : eventosDoDia;
    final resumo = prioritarios.take(_limiteResumo).toList(growable: false);
    final proximo = nextUpcomingScheduleEvent(orders ?? const [], agora);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (proximo != null && !resumo.contains(proximo)) ...[
          _ProximoServicoCard(event: proximo),
          const SizedBox(height: 10),
        ],
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Semana anterior',
                      onPressed: () =>
                          onSelecionarDia(addCalendarDays(selected, -7)),
                      icon: const WorkinIcon(WorkinIcons.chevronEsquerda),
                    ),
                    Expanded(
                      child: Text(
                        hoje
                            ? 'Hoje · ${AppFormatters.date(selected)}'
                            : AppFormatters.date(selected),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Próxima semana',
                      onPressed: () =>
                          onSelecionarDia(addCalendarDays(selected, 7)),
                      icon: const WorkinIcon(WorkinIcons.chevronDireita),
                    ),
                  ],
                ),
                ScheduleWeekStrip(
                  weekStart: weekStart,
                  selectedDay: selected,
                  eventsByDay: eventsByDay,
                  onDayTap: onSelecionarDia,
                  leadingWidth: 0,
                ),
                const Divider(height: 12, color: AppColors.divider),
                eventsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                  error: (_, _) => HomeNotice(
                    icon: WorkinIcons.atualizar,
                    label:
                        'Não foi possível carregar a agenda. Tentar novamente',
                    onTap: () => invalidateSchedule(ref),
                  ),
                  data: (_) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Text(
                                _resumoDoDia(dayEvents.length),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Novo compromisso',
                            onPressed: onNovoCompromisso,
                            icon: const WorkinIcon(
                              WorkinIcons.mais,
                              color: AppColors.primary,
                            ),
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.primaryLight,
                              minimumSize: const Size.square(44),
                            ),
                          ),
                        ],
                      ),
                      if (resumo.isNotEmpty) const SizedBox(height: 4),
                      for (var i = 0; i < resumo.length; i++) ...[
                        if (i > 0)
                          const Divider(height: 1, color: AppColors.divider),
                        ScheduleEventTile(
                          event: resumo[i],
                          day: selected,
                          isProvider: true,
                          isNext: resumo[i] == proximo,
                        ),
                      ],
                      if (dayEvents.length > resumo.length) ...[
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: () => showScheduleSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => _AgendaDoDiaSheet(
                              day: selected,
                              range: range,
                            ),
                          ),
                          child: Text(
                            'Ver todos os ${dayEvents.length} eventos',
                          ),
                        ),
                      ],
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 4,
                        children: [
                          if (dayEvents.isEmpty)
                            TextButton(
                              onPressed: () =>
                                  context.go('/provider/requests'),
                              child: const Text('Por solicitação'),
                            ),
                          TextButton(
                            onPressed: () => showAgendarServicoSheet(
                              context,
                              initialDate: selected,
                            ),
                            child: const Text('Agendar serviço'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

Iterable<ScheduleEvent> _ordemDoDia(List<ScheduleEvent> eventos) sync* {
  yield* eventos.where((event) => event.diaInteiro);
  yield* eventos.where((event) => !event.diaInteiro);
}

String _resumoDoDia(int total) => switch (total) {
  0 => 'Nenhum agendamento neste dia',
  1 => '1 evento no dia',
  _ => '$total eventos no dia',
};

class _AgendaDoDiaSheet extends ConsumerWidget {
  final DateTime day;
  final ScheduleRange range;

  const _AgendaDoDiaSheet({required this.day, required this.range});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventsAsync = ref
        .watch(scheduleByDayProvider(range))
        .whenData(
          (events) =>
              _ordemDoDia(events[day] ?? const []).toList(growable: false),
        );
    return SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.8,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Agenda do dia',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          AppFormatters.date(day),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar agenda do dia',
                    onPressed: () => Navigator.pop(context),
                    icon: const WorkinIcon(WorkinIcons.fechar),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),
            Expanded(
              child: eventsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: HomeNotice(
                    icon: WorkinIcons.atualizar,
                    label:
                        'Não foi possível carregar a agenda. Tentar novamente',
                    onTap: () => invalidateSchedule(ref),
                  ),
                ),
                data: (eventos) => eventos.isEmpty
                    ? Center(child: Text(_resumoDoDia(0)))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 18),
                        itemCount: eventos.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: AppColors.divider),
                        itemBuilder: (_, i) => ScheduleEventTile(
                          event: eventos[i],
                          day: day,
                          isProvider: true,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProximoServicoCard extends StatelessWidget {
  final ScheduleEvent event;

  const _ProximoServicoCard({required this.event});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () =>
            context.push('/provider/orders/${Uri.encodeComponent(event.id)}'),
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              const WorkinIcon(WorkinIcons.agendaConfirmada, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Próximo serviço',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textTertiary,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      event.titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${AppFormatters.date(event.inicio)} · ${AppFormatters.time(event.inicio)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const WorkinIcon(
                WorkinIcons.chevronDireita,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
