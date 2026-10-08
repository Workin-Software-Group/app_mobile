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
}

class ScheduleEvent {
  final String id;
  final String titulo;
  final String? clienteNome;
  final DateTime inicio;
  final DateTime fim;
  final String status;

  const ScheduleEvent({
    required this.id,
    required this.titulo,
    this.clienteNome,
    required this.inicio,
    required this.fim,
    required this.status,
  });

  factory ScheduleEvent.fromOrder(OrderModel order) {
    final agendada = order.dataAgendada;
    if (agendada == null) {
      throw ArgumentError('OS ${order.id} sem data agendada');
    }
    final inicio = agendada.toLocal();
    final minutos = order.minutosDuracaoEfetivos ?? 60;
    final fim = (order.dataFim ?? inicio.add(Duration(minutes: minutos)))
        .toLocal();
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
    ScheduleStatus.pendente => AppColors.warning,
    ScheduleStatus.emAndamento => AppColors.primary,
    ScheduleStatus.bloqueado => AppColors.textSecondary,
    ScheduleStatus.indisponivel => AppColors.surfaceVariant,
    _ => AppColors.info,
  };

  String? get statusLabel => switch (status) {
    ScheduleStatus.emAndamento => 'EM ANDAMENTO',
    ScheduleStatus.agendado => 'AGENDADO',
    ScheduleStatus.pendente => 'PENDENTE',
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
}

DateTime startOfDay(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime weekStartFor(DateTime date) {
  final day = startOfDay(date);
  return day.subtract(Duration(days: day.weekday - 1));
}

DateTime monthStartFor(DateTime date) => DateTime(date.year, date.month);

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

Map<DateTime, List<ScheduleEvent>> groupEventsByDay(
  Iterable<ScheduleEvent> events,
) {
  final porDia = <DateTime, List<ScheduleEvent>>{};
  for (final event in events) {
    (porDia[startOfDay(event.inicio)] ??= []).add(event);
  }
  return porDia;
}

String formatOccupiedHours(num hours) => hours % 1 == 0
    ? '${hours.toStringAsFixed(0)}h'
    : '${hours.toStringAsFixed(1)}h';
