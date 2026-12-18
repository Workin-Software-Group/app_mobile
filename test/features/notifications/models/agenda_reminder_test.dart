import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/notifications/models/notificacao_prefs.dart';
import 'package:workin/features/schedule/models/schedule_event.dart';

ScheduleEvent _evento({
  required String id,
  required DateTime inicio,
  String titulo = 'Consulta',
  String status = ScheduleStatus.pessoal,
  String? cliente,
}) => ScheduleEvent(
  id: id,
  titulo: titulo,
  inicio: inicio,
  fim: inicio.add(const Duration(hours: 1)),
  status: status,
  clienteNome: cliente,
);

void main() {
  final agora = DateTime(2026, 12, 18, 10);

  test('item sem lembrete próprio não agenda aviso', () {
    expect(
      montarLembretesAgenda(
        eventos: [_evento(id: '1', inicio: agora.add(const Duration(hours: 2)))],
        minutosPorEvento: const {'1': kLembreteAgendaDesligado},
        agora: agora,
        isProvider: false,
      ),
      isEmpty,
    );
    expect(
      montarLembretesAgenda(
        eventos: [_evento(id: '1', inicio: agora.add(const Duration(hours: 2)))],
        minutosPorEvento: const {},
        agora: agora,
        isProvider: false,
      ),
      isEmpty,
    );
  });

  test('cada item usa o próprio tempo de antecedência', () {
    final lembretes = montarLembretesAgenda(
      eventos: [
        ScheduleEvent.bloqueio(
          id: 'b',
          inicio: agora.add(const Duration(hours: 2)),
          fim: agora.add(const Duration(hours: 3)),
        ),
        _evento(id: 'passado', inicio: agora.subtract(const Duration(hours: 1))),
        _evento(id: 'futuro', inicio: agora.add(const Duration(hours: 2))),
        _evento(
          id: 'outro',
          inicio: agora.add(const Duration(hours: 3)),
          titulo: 'Reunião',
        ),
      ],
      minutosPorEvento: const {'futuro': 30, 'outro': 60},
      agora: agora,
      isProvider: true,
    );
    expect(lembretes, hasLength(2));
    expect(lembretes.first.quando, DateTime(2026, 12, 18, 11, 30));
    expect(lembretes.first.payload, 'provider');
    expect(lembretes.first.corpo, 'Compromisso em 30 minutos: Consulta');
    expect(lembretes.last.quando, DateTime(2026, 12, 18, 12));
  });

  test('no horário avisa no início do serviço', () {
    final inicio = agora.add(const Duration(hours: 1));
    final lembretes = montarLembretesAgenda(
      eventos: [
        _evento(
          id: 'os',
          inicio: inicio,
          titulo: 'Elétrica',
          status: ScheduleStatus.agendado,
          cliente: 'Maria',
        ),
      ],
      minutosPorEvento: const {'os': 0},
      agora: agora,
      isProvider: false,
    );
    expect(lembretes.single.quando, inicio);
    expect(lembretes.single.payload, 'client');
    expect(lembretes.single.corpo, 'Serviço começando agora: Elétrica · Maria');
  });

  test('rotulos da antecedência', () {
    expect(rotuloAntecedenciaAgenda(30), '30 minutos antes');
    expect(rotuloAntecedenciaAgenda(60), '1 hora antes');
    expect(rotuloAntecedenciaAgenda(1440), '1 dia antes');
    expect(rotuloAntecedenciaAgenda(kLembreteAgendaDesligado), 'Desligado');
  });
}
