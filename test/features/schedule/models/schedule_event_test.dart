import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/orders/models/order_model.dart';
import 'package:workin/features/schedule/models/schedule_event.dart';

void main() {
  test('converte OS em evento de agenda com duração da ordem', () {
    final inicio = DateTime(2026, 9, 29, 10, 0);
    final evento = ScheduleEvent.fromOrder(
      OrderModel(
        id: 'os-1',
        codigoOs: 'OS-1',
        status: 'AGENDADO',
        valorFinal: 120,
        dataAgendada: inicio,
        duracaoMinutos: 90,
        servicoTitulo: 'Reparo',
        clienteNome: 'Ana',
      ),
    );

    expect(evento.inicio, inicio);
    expect(evento.fim, inicio.add(const Duration(minutes: 90)));
    expect(evento.durationHours, 1.5);
    expect(sameDay(evento.inicio, DateTime(2026, 9, 29)), isTrue);
  });

  test('converte datas UTC da API para o horário local', () {
    final inicioUtc = DateTime.utc(2026, 9, 30, 1, 0);
    final fimUtc = DateTime.utc(2026, 9, 30, 2, 30);
    final evento = ScheduleEvent.fromOrder(
      OrderModel.fromJson({
        'id': 'os-utc',
        'codigo_os': 'OS-UTC',
        'status': 'AGENDADO',
        'valor_final': 100,
        'data_agendada': inicioUtc.toIso8601String(),
        'data_fim': fimUtc.toIso8601String(),
      }),
    );

    final inicioLocal = inicioUtc.toLocal();
    expect(evento.inicio.isUtc, isFalse);
    expect(evento.fim.isUtc, isFalse);
    expect(evento.inicio, inicioLocal);
    expect(evento.fim, fimUtc.toLocal());
    expect(startOfDay(evento.inicio), startOfDay(inicioLocal));
    expect(
      evento.startHourFraction,
      inicioLocal.hour + inicioLocal.minute / 60.0,
    );
    expect(evento.durationHours, 1.5);
  });

  test('eventsOverlap detecta cruzamento de intervalos', () {
    final a0 = DateTime(2026, 9, 29, 10);
    final a1 = DateTime(2026, 9, 29, 11);
    final b0 = DateTime(2026, 9, 29, 10, 30);
    final b1 = DateTime(2026, 9, 29, 12);
    expect(eventsOverlap(a0, a1, b0, b1), isTrue);
    expect(
      eventsOverlap(a0, a1, a1, b1),
      isFalse,
    );
  });

  test('overlappingScheduleEvents ignora excludeId', () {
    final eventos = [
      ScheduleEvent(
        id: 'a',
        titulo: 'A',
        inicio: DateTime(2026, 9, 29, 9),
        fim: DateTime(2026, 9, 29, 10),
        status: ScheduleStatus.agendado,
      ),
      ScheduleEvent.bloqueio(
        id: 'b',
        inicio: DateTime(2026, 9, 29, 9, 30),
        fim: DateTime(2026, 9, 29, 11),
      ),
    ];
  final hits = overlappingScheduleEvents(
      eventos,
      DateTime(2026, 9, 29, 9, 45),
      DateTime(2026, 9, 29, 10, 15),
      excludeId: 'a',
    );
    expect(hits.map((e) => e.id), ['b']);
  });

  test('nextUpcomingScheduleEvent ignora bloqueios e passado', () {
    final agora = DateTime(2026, 9, 29, 12);
    final eventos = [
      ScheduleEvent(
        id: 'passado',
        titulo: 'P',
        inicio: DateTime(2026, 9, 29, 8),
        fim: DateTime(2026, 9, 29, 9),
        status: ScheduleStatus.agendado,
      ),
      ScheduleEvent.bloqueio(
        id: 'blk',
        inicio: DateTime(2026, 9, 29, 14),
        fim: DateTime(2026, 9, 29, 15),
      ),
      ScheduleEvent(
        id: 'depois',
        titulo: 'D',
        inicio: DateTime(2026, 9, 29, 16),
        fim: DateTime(2026, 9, 29, 17),
        status: ScheduleStatus.agendado,
      ),
      ScheduleEvent(
        id: 'antes',
        titulo: 'A',
        inicio: DateTime(2026, 9, 29, 13),
        fim: DateTime(2026, 9, 29, 14),
        status: ScheduleStatus.agendado,
      ),
    ];
    expect(nextUpcomingScheduleEvent(eventos, agora)?.id, 'antes');
  });

  test('filtrarAgendaPorTipo mantém só o tipo escolhido', () {
    final dia = DateTime(2026, 9, 29);
    final porDia = {
      dia: [
        ScheduleEvent(
          id: 'os',
          titulo: 'OS',
          inicio: DateTime(2026, 9, 29, 9),
          fim: DateTime(2026, 9, 29, 10),
          status: ScheduleStatus.agendado,
        ),
        ScheduleEvent.bloqueio(
          id: 'blk',
          inicio: DateTime(2026, 9, 29, 11),
          fim: DateTime(2026, 9, 29, 12),
        ),
        ScheduleEvent(
          id: 'p',
          titulo: 'Pessoal',
          inicio: DateTime(2026, 9, 29, 13),
          fim: DateTime(2026, 9, 29, 14),
          status: ScheduleStatus.pessoal,
        ),
      ],
    };
    expect(
      filtrarAgendaPorTipo(porDia, TipoAgenda.servico)[dia]!.map((e) => e.id),
      ['os'],
    );
    expect(
      filtrarAgendaPorTipo(porDia, TipoAgenda.bloqueio)[dia]!.map((e) => e.id),
      ['blk'],
    );
    expect(filtrarAgendaPorTipo(porDia, TipoAgenda.todos)[dia]!.length, 3);
  });

  test('rejeita OS sem data agendada', () {
    expect(
      () => ScheduleEvent.fromOrder(
        const OrderModel(
          id: 'os-sem-data',
          codigoOs: 'OS-0',
          status: 'AGENDADO',
          valorFinal: 0,
        ),
      ),
      throwsArgumentError,
    );
  });
}
