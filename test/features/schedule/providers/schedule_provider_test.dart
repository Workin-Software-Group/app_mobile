import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/schedule/models/schedule_event.dart';
import 'package:workin/features/schedule/providers/schedule_provider.dart';

ScheduleEvent _os(String id, DateTime inicio, {int minutos = 60}) =>
    ScheduleEvent(
      id: id,
      titulo: 'Serviço $id',
      inicio: inicio,
      fim: inicio.add(Duration(minutes: minutos)),
      status: ScheduleStatus.agendado,
    );

ScheduleEvent _bloqueio(String id, DateTime inicio, {int minutos = 60}) =>
    ScheduleEvent.bloqueio(
      id: id,
      inicio: inicio,
      fim: inicio.add(Duration(minutes: minutos)),
    );

void main() {
  final inicioSemana = DateTime(2026, 9, 28);
  final fimSemana = inicioSemana.add(const Duration(days: 7));

  group('combineScheduleEvents', () {
    test('mantém só OS e bloqueios do período, em ordem cronológica', () {
      final ordens = AsyncValue.data([
        _os('semana-passada', DateTime(2026, 9, 25, 10)),
        _os('quarta', DateTime(2026, 9, 30, 14)),
        _os('segunda', DateTime(2026, 9, 28, 9)),
        _os('proxima-semana', DateTime(2026, 10, 5, 8)),
      ]);
      final bloqueios = AsyncValue.data([
        _bloqueio('bloqueio-terca', DateTime(2026, 9, 29, 12)),
        _bloqueio('bloqueio-fora', DateTime(2026, 10, 12, 12)),
      ]);

      final resultado = combineScheduleEvents(
        ordens,
        bloqueios,
        inicioSemana,
        fimSemana,
      );

      expect(resultado.requireValue.map((e) => e.id), [
        'segunda',
        'bloqueio-terca',
        'quarta',
      ]);
    });

    test('inclui evento que atravessa o início ou o fim do período', () {
      final resultado = combineScheduleEvents(
        AsyncValue.data([
          _os('domingo-noite', DateTime(2026, 9, 27, 23), minutos: 120),
          _os('domingo-seguinte', DateTime(2026, 10, 4, 23), minutos: 120),
        ]),
        const AsyncValue.data(<ScheduleEvent>[]),
        inicioSemana,
        fimSemana,
      );

      expect(resultado.requireValue.map((e) => e.id), [
        'domingo-noite',
        'domingo-seguinte',
      ]);
    });

    test('exclui evento que termina exatamente no início do período', () {
      final resultado = combineScheduleEvents(
        AsyncValue.data([_os('encostado', DateTime(2026, 9, 27, 23))]),
        const AsyncValue.data(<ScheduleEvent>[]),
        inicioSemana,
        fimSemana,
      );

      expect(resultado.requireValue, isEmpty);
    });

    test('fica em loading enquanto não há dados', () {
      final resultado = combineScheduleEvents(
        const AsyncValue.loading(),
        const AsyncValue.data(<ScheduleEvent>[]),
        inicioSemana,
        fimSemana,
      );

      expect(resultado.isLoading, isTrue);
      expect(resultado.hasValue, isFalse);
    });

    test('propaga o erro quando não há dados', () {
      final resultado = combineScheduleEvents(
        const AsyncValue.data(<ScheduleEvent>[]),
        AsyncValue.error(Exception('falha'), StackTrace.empty),
        inicioSemana,
        fimSemana,
      );

      expect(resultado.hasError, isTrue);
    });

    test('mantém os dados anteriores durante o refresh', () {
      final anterior = AsyncValue.data([
        _os('segunda', DateTime(2026, 9, 28, 9)),
      ]);
      final recarregando = const AsyncLoading<List<ScheduleEvent>>()
          .copyWithPrevious(anterior);

      final resultado = combineScheduleEvents(
        recarregando,
        const AsyncValue.data(<ScheduleEvent>[]),
        inicioSemana,
        fimSemana,
      );

      expect(resultado.isLoading, isFalse);
      expect(resultado.requireValue.map((e) => e.id), ['segunda']);
    });
  });

  test('groupEventsByDay agrupa pelo início do dia local', () {
    final porDia = groupEventsByDay([
      _os('manha', DateTime(2026, 9, 29, 8)),
      _os('noite', DateTime(2026, 9, 29, 22)),
      _os('dia-seguinte', DateTime(2026, 9, 30, 9)),
    ]);

    expect(porDia.keys, [DateTime(2026, 9, 29), DateTime(2026, 9, 30)]);
    expect(porDia[DateTime(2026, 9, 29)]!.map((e) => e.id), ['manha', 'noite']);
  });

  test('compromisso de vários dias aparece em cada dia da faixa', () {
    final inicio = DateTime(2026, 9, 28);
    final fim = DateTime(2026, 10, 1);
    final compromisso = ScheduleEvent(
      id: 'compromisso',
      titulo: 'Viagem',
      inicio: inicio,
      fim: fim,
      status: ScheduleStatus.pessoal,
      diaInteiro: true,
    );
    final resultado = combineScheduleEvents(
      const AsyncValue.data([]),
      const AsyncValue.data([]),
      DateTime(2026, 9, 29),
      DateTime(2026, 10, 2),
      personalAsync: AsyncValue.data([compromisso]),
    );
    final porDia = groupEventsByDay(
      resultado.requireValue,
      start: DateTime(2026, 9, 29),
      end: DateTime(2026, 10, 2),
    );

    expect(porDia, {
      DateTime(2026, 9, 29): [compromisso],
      DateTime(2026, 9, 30): [compromisso],
    });
  });
}
