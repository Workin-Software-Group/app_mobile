import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:workin/features/schedule/models/schedule_event.dart';
import 'package:workin/features/schedule/widgets/schedule_day_view.dart';

ScheduleEvent _compromisso(DateTime data, String titulo, {int minutos = 90}) {
  final inicio = DateTime(data.year, data.month, data.day, 8);
  return ScheduleEvent(
    id: titulo,
    titulo: titulo,
    inicio: inicio,
    fim: inicio.add(Duration(minutes: minutos)),
    status: ScheduleStatus.pessoal,
  );
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets(
    'semana em tela estreita quebra o título e permite rolar até o último dia',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final inicio = DateTime(2026, 12, 14);
      final dias = [for (var i = 0; i < 7; i++) addCalendarDays(inicio, i)];
      final primeiro = _compromisso(
        dias.first,
        'Manutenção do ar-condicionado',
      );
      final ultimo = _compromisso(
        dias.last,
        'Revisar calendário da próxima semana',
      );
      ScheduleEvent? aberto;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScheduleTimeline(
              days: dias,
              eventsByDay: {
                dias.first: [primeiro],
                dias.last: [ultimo],
              },
              selectedWeekDay: dias.first,
              onWeekDayTap: (_) {},
              onEventTap: (event) => aberto = event,
              onRefresh: () async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final titulo = tester.renderObject<RenderParagraph>(
        find.text(primeiro.titulo),
      );
      expect(titulo.didExceedMaxLines, isFalse);
      expect(titulo.size.height, greaterThan(16));
      final hora = find.text('08:00');
      final posicaoHora = tester.getTopRight(hora).dx;
      final horizontal = find.byWidgetPredicate(
        (widget) =>
            widget is SingleChildScrollView &&
            widget.scrollDirection == Axis.horizontal,
      );
      await tester.drag(horizontal, const Offset(-650, 0));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(ultimo.titulo));
      await tester.pumpAndSettle();
      expect(tester.getTopRight(hora).dx, closeTo(posicaoHora, 0.01));
      await tester.tap(find.text(ultimo.titulo));
      expect(aberto, same(ultimo));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('evento curto na visão diária acomoda fonte maior', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final dia = DateTime(2026, 12, 18);
    final evento = _compromisso(dia, 'Consulta', minutos: 10);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 720),
              textScaler: TextScaler.linear(2),
            ),
            child: ScheduleTimeline(
              days: [dia],
              eventsByDay: {
                dia: [evento],
              },
              onEventTap: (_) {},
              onRefresh: () async {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final titulo = tester.renderObject<RenderParagraph>(
      find.text(evento.titulo),
    );
    expect(titulo.didExceedMaxLines, isFalse);
    expect(titulo.size.height, greaterThan(24));
    expect(tester.takeException(), isNull);
  });
}
