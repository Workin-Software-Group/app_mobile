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
