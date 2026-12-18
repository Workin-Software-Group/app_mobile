import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:workin/core/utils/formatters.dart';
import 'package:workin/features/schedule/models/schedule_event.dart';
import 'package:workin/features/schedule/providers/schedule_provider.dart';
import 'package:workin/features/schedule/widgets/agenda_home_card.dart';
import 'package:workin/features/schedule/widgets/schedule_event_tile.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('dia cheio mantém três itens na Home e abre a lista rolável', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final hoje = startOfDay(DateTime.now());
    final dia = addCalendarDays(hoje, 7);
    final eventos = [
      for (var i = 1; i <= 18; i++)
        ScheduleEvent(
          id: '$i',
          titulo: 'Compromisso ${i.toString().padLeft(2, '0')}',
          inicio: DateTime(dia.year, dia.month, dia.day, i),
          fim: DateTime(dia.year, dia.month, dia.day, i, 30),
          status: ScheduleStatus.pessoal,
        ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          personalEventsProvider.overrideWith((_) async => eventos),
          scheduleOrdersProvider.overrideWith((_, _) async => const []),
          blocksProvider.overrideWith((_) async => const []),
        ],
        child: const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: AgendaHomeCard())),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Próxima semana'));
    await tester.pumpAndSettle();

    expect(find.text('18 eventos no dia'), findsOneWidget);
    expect(find.byType(ScheduleEventTile), findsNWidgets(3));
    expect(find.text('Compromisso 04'), findsNothing);
    expect(find.text('até 01:30'), findsOneWidget);

    await tester.tap(find.text('Ver todos os 18 eventos'));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(
      find.descendant(of: sheet, matching: find.text(AppFormatters.date(dia))),
      findsOneWidget,
    );
    final ultimo = find.text('Compromisso 18');
    final lista = find.descendant(of: sheet, matching: find.byType(Scrollable));
    expect(ultimo, findsNothing);
    await tester.scrollUntilVisible(ultimo, 300, scrollable: lista);
    await tester.pumpAndSettle();
    await tester.tap(ultimo);
    await tester.pumpAndSettle();
    expect(find.text('Editar'), findsOneWidget);
  });

  testWidgets(
    'o resumo de hoje prioriza eventos do dia inteiro e em andamento',
    (tester) async {
      final agora = DateTime.now();
      final hoje = startOfDay(agora);
      final diaInteiro = ScheduleEvent(
        id: 'dia-inteiro',
        titulo: 'Viagem de trabalho',
        inicio: hoje,
        fim: addCalendarDays(hoje, 1),
        diaInteiro: true,
        status: ScheduleStatus.pessoal,
      );
      final emAndamento = ScheduleEvent(
        id: 'os',
        titulo: 'Instalação em andamento',
        inicio: agora.subtract(const Duration(minutes: 1)),
        fim: agora.add(const Duration(hours: 1)),
        status: ScheduleStatus.emAndamento,
      );
      final passados = [
        for (var i = 1; i <= 5; i++)
          ScheduleEvent(
            id: 'passado-$i',
            titulo: 'Visita $i',
            inicio: hoje.subtract(Duration(hours: i)),
            fim: agora.subtract(const Duration(seconds: 1)),
            status: ScheduleStatus.pessoal,
          ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            personalEventsProvider.overrideWith(
              (_) async => [diaInteiro, ...passados],
            ),
            scheduleOrdersProvider.overrideWith((_, _) async => [emAndamento]),
            blocksProvider.overrideWith((_) async => const []),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: AgendaHomeCard()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final resumo = tester
          .widgetList<ScheduleEventTile>(find.byType(ScheduleEventTile))
          .toList();
      expect(resumo.first.event, diaInteiro);
      expect(resumo[1].event, emAndamento);
      expect(find.text('Instalação em andamento'), findsOneWidget);
    },
  );
}
