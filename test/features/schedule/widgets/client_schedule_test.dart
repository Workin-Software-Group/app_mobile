import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:workin/features/schedule/models/schedule_event.dart';
import 'package:workin/features/schedule/providers/schedule_provider.dart';
import 'package:workin/features/schedule/screens/schedule_screen.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets(
    'cliente vê compromissos e abre solicitação na data selecionada',
    (tester) async {
      final dia = addCalendarDays(startOfDay(DateTime.now()), 5);
      final compromisso = ScheduleEvent(
        id: 'privado',
        titulo: 'Consulta pessoal',
        inicio: dia,
        fim: addCalendarDays(dia, 1),
        status: ScheduleStatus.pessoal,
        diaInteiro: true,
      );
      final router = GoRouter(
        initialLocation: '/client/schedule',
        routes: [
          GoRoute(
            path: '/client/schedule',
            builder: (_, _) =>
                ScheduleScreen(isProvider: false, initialDate: dia),
          ),
          GoRoute(
            path: '/create-request',
            builder: (_, state) => Scaffold(
              body: Text(
                'Data enviada ${state.uri.queryParameters['dataAtendimento']}',
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clientPersonalEventsProvider.overrideWith(
              (_) async => [compromisso],
            ),
            clientRequestedEventsProvider.overrideWith((_) async => const []),
            scheduleOrdersProvider.overrideWith((_, _) async => const []),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Consulta pessoal'), findsOneWidget);
      expect(find.text('Todos'), findsOneWidget);
      await tester.tap(find.text('Serviço'));
      await tester.pumpAndSettle();
      expect(find.text('Consulta pessoal'), findsNothing);
      await tester.tap(find.text('Pessoal'));
      await tester.pumpAndSettle();
      expect(find.text('Consulta pessoal'), findsOneWidget);
      await tester.tap(find.byTooltip('Adicionar à agenda'));
      await tester.pumpAndSettle();
      expect(find.text('Novo compromisso'), findsOneWidget);
      await tester.tap(find.text('Nova solicitação'));
      await tester.pumpAndSettle();
      expect(
        find.text('Data enviada ${dia.toIso8601String().split('T').first}'),
        findsOneWidget,
      );
    },
  );

  testWidgets('Hoje volta para o dia atual na aba Dia', (tester) async {
    final hoje = startOfDay(DateTime.now());
    final outroDia = addCalendarDays(hoje, 12);
    final fmt = DateFormat('EEE, d MMM yyyy', 'pt_BR');
    final router = GoRouter(
      initialLocation: '/client/schedule',
      routes: [
        GoRoute(
          path: '/client/schedule',
          builder: (_, _) =>
              ScheduleScreen(isProvider: false, initialDate: outroDia),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clientPersonalEventsProvider.overrideWith((_) async => const []),
          clientRequestedEventsProvider.overrideWith((_) async => const []),
          scheduleOrdersProvider.overrideWith((_, _) async => const []),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(fmt.format(outroDia)), findsOneWidget);

    await tester.tap(find.text('Semana'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ir para hoje'));
    await tester.pumpAndSettle();

    expect(find.text(fmt.format(hoje)), findsOneWidget);
    expect(find.text(fmt.format(outroDia)), findsNothing);
  });
}
