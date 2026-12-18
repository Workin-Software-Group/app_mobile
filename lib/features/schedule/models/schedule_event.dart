import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../orders/models/order_model.dart';

abstract final class ScheduleStatus {
  static const pendente = 'PENDENTE';
  static const agendado = 'AGENDADO';
  static const emAndamento = 'EM_ANDAMENTO';
  static const bloqueado = 'BLOQUEADO';
  static const indisponivel = 'INDISPONIVEL';
  static const pagamentoConfirmado = 'PAGAMENTO_CONFIRMADO';
  static const aguardandoPagamento = 'AGUARDANDO_PAGAMENTO';
  static const pessoal = 'PESSOAL';
  static const solicitacao = 'SOLICITACAO';
}

class ScheduleEvent {
  final String id;
  final String titulo;
  final String? clienteNome;
  final DateTime inicio;
  final DateTime fim;
  final String status;
  final String? local;
  final String? descricao;
  final bool diaInteiro;

  const ScheduleEvent({
    required this.id,
    required this.titulo,
    this.clienteNome,
    required this.inicio,
    required this.fim,
    required this.status,
    this.local,
    this.descricao,
    this.diaInteiro = false,
  });

  factory ScheduleEvent.fromOrder(OrderModel order) {
    final agendada = order.dataAgendada;
    if (agendada == null) {
      throw ArgumentError('OS ${order.id} sem data agendada');
    }
    final inicio = agendada.toLocal();
    final inicioReal = order.dataInicio?.toLocal();
    final dataFim = order.dataFim?.toLocal();
    final inicioPrevisto =
        order.status == ScheduleStatus.emAndamento &&
            inicioReal != null &&
            inicioReal.isAfter(inicio)
        ? inicioReal
        : inicio;
    final fim = dataFim != null && dataFim.isAfter(inicio)
        ? dataFim
        : inicioPrevisto.add(Duration(minutes: order.duracaoMinutos ?? 60));
    return ScheduleEvent(
      id: order.id,
      titulo: order.servicoTitulo ?? 'Serviço',
      clienteNome: order.clienteNome,
      inicio: inicio,
      fim: fim,
      status: order.status,
    );
  }

  factory ScheduleEvent.bloqueio({
    required String id,
    required DateTime inicio,
    required DateTime fim,
  }) => ScheduleEvent(
    id: id,
    titulo: 'BLOQUEADO',
    inicio: inicio,
    fim: fim,
    status: ScheduleStatus.bloqueado,
  );

  Color get color => switch (status) {
    ScheduleStatus.solicitacao ||
    ScheduleStatus.pendente ||
    ScheduleStatus.aguardandoPagamento ||
    ScheduleStatus.emAndamento => AppColors.warning,
    ScheduleStatus.pessoal => AppColors.success,
    ScheduleStatus.bloqueado => AppColors.textSecondary,
    ScheduleStatus.indisponivel => AppColors.surfaceVariant,
    _ => AppColors.info,
  };

  String? get statusLabel => switch (status) {
    ScheduleStatus.emAndamento => 'EM ANDAMENTO',
    ScheduleStatus.agendado => 'AGENDADO',
    ScheduleStatus.pendente => 'PENDENTE',
    ScheduleStatus.aguardandoPagamento => 'AGUARDANDO PAGAMENTO',
    ScheduleStatus.pessoal => 'COMPROMISSO PESSOAL',
    ScheduleStatus.solicitacao => 'SOLICITAÇÃO',
    ScheduleStatus.bloqueado || ScheduleStatus.indisponivel => null,
    _ => status.replaceAll('_', ' '),
  };

  Color get textColor => switch (status) {
    ScheduleStatus.indisponivel => AppColors.textTertiary,
    _ => AppColors.dark,
  };

  double get startHourFraction => inicio.hour + inicio.minute / 60.0;
  double get durationHours =>
      fim.difference(inicio).inMinutes.clamp(15, 24 * 60) / 60.0;
  bool get isBlock => status == ScheduleStatus.bloqueado;
  bool get isPersonal => status == ScheduleStatus.pessoal;
  bool get isRequest => status == ScheduleStatus.solicitacao;
  bool get isService => !isBlock && !isPersonal && !isRequest;
}

enum TipoAgenda { todos, servico, pessoal, solicitacao, bloqueio }

bool eventoDoTipo(ScheduleEvent event, TipoAgenda tipo) => switch (tipo) {
  TipoAgenda.todos => true,
  TipoAgenda.servico => event.isService,
  TipoAgenda.pessoal => event.isPersonal,
  TipoAgenda.solicitacao => event.isRequest,
  TipoAgenda.bloqueio => event.isBlock,
};

Map<DateTime, List<ScheduleEvent>> filtrarAgendaPorTipo(
  Map<DateTime, List<ScheduleEvent>> porDia,
  TipoAgenda tipo,
) {
  if (tipo == TipoAgenda.todos) return porDia;
  final filtrado = <DateTime, List<ScheduleEvent>>{};
  for (final entry in porDia.entries) {
    final eventos = [
      for (final event in entry.value)
        if (eventoDoTipo(event, tipo)) event,
    ];
    if (eventos.isNotEmpty) filtrado[entry.key] = eventos;
  }
  return filtrado;
}

DateTime startOfDay(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime addCalendarDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

DateTime weekStartFor(DateTime date) {
  final day = startOfDay(date);
  return addCalendarDays(day, 1 - day.weekday);
}

DateTime monthStartFor(DateTime date) => DateTime(date.year, date.month);

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

Map<DateTime, List<ScheduleEvent>> groupEventsByDay(
  Iterable<ScheduleEvent> events, {
  DateTime? start,
  DateTime? end,
}) {
  final porDia = <DateTime, List<ScheduleEvent>>{};
  for (final event in events) {
    final firstDay = startOfDay(event.inicio);
    var day = start != null && firstDay.isBefore(start) ? start : firstDay;
    final limit = end != null && end.isBefore(event.fim) ? end : event.fim;
    for (; day.isBefore(limit); day = addCalendarDays(day, 1)) {
      (porDia[day] ??= []).add(event);
    }
  }
  return porDia;
}

String formatOccupiedHours(num hours) => hours % 1 == 0
    ? '${hours.toStringAsFixed(0)}h'
    : '${hours.toStringAsFixed(1)}h';

bool eventsOverlap(
  DateTime aStart,
  DateTime aEnd,
  DateTime bStart,
  DateTime bEnd,
) =>
    aEnd.isAfter(aStart) &&
    bEnd.isAfter(bStart) &&
    bEnd.isAfter(aStart) &&
    bStart.isBefore(aEnd);

/// Eventos já carregados que cruzam o intervalo [inicio, fim).
List<ScheduleEvent> overlappingScheduleEvents(
  Iterable<ScheduleEvent> events,
  DateTime inicio,
  DateTime fim, {
  String? excludeId,
}) {
  return events
      .where(
        (event) =>
            excludeId != event.id &&
            eventsOverlap(event.inicio, event.fim, inicio, fim),
      )
      .toList(growable: false);
}

/// Menor `inicio` estritamente após [agora] entre OS (ignora bloqueios).
ScheduleEvent? nextUpcomingScheduleEvent(
  Iterable<ScheduleEvent> events,
  DateTime agora,
) {
  ScheduleEvent? proximo;
  for (final event in events) {
    if (event.isBlock ||
        event.isPersonal ||
        event.isRequest ||
        event.status == ScheduleStatus.aguardandoPagamento ||
        !event.inicio.isAfter(agora)) {
      continue;
    }
    if (proximo == null || event.inicio.isBefore(proximo.inicio)) {
      proximo = event;
    }
  }
  return proximo;
}
