import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workin/core/network/api_client.dart';
import 'package:workin/features/schedule/models/schedule_event.dart';
import 'package:workin/features/schedule/providers/schedule_provider.dart';
import 'package:workin/features/schedule/screens/schedule_screen.dart';
import 'package:workin/features/schedule/widgets/personal_event_sheet.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(ApiClient.reset);

  testWidgets('mostra compromisso de dia inteiro e abre seus detalhes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final dia = startOfDay(DateTime.now());
    final compromisso = ScheduleEvent(
      id: 'pessoal',
      titulo: 'Viagem',
      inicio: dia,
      fim: addCalendarDays(dia, 1),
      status: ScheduleStatus.pessoal,
      diaInteiro: true,
      descricao: 'Revisar a reserva',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          personalEventsProvider.overrideWith((_) async => [compromisso]),
          scheduleOrdersProvider.overrideWith((_, _) async => const []),
          blocksProvider.overrideWith((_) async => const []),
        ],
        child: const MaterialApp(home: ScheduleScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dia inteiro'), findsOneWidget);
    await tester.tap(find.text('Viagem'));
    await tester.pumpAndSettle();
    expect(find.text('Revisar a reserva'), findsOneWidget);
    expect(find.text('Editar'), findsOneWidget);
    expect(find.text('Excluir'), findsOneWidget);
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Semana'));
    await tester.pumpAndSettle();
    expect(find.text('Viagem'), findsOneWidget);
    await tester.tap(find.text('Mês'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('${dia.day}'));
    await tester.pumpAndSettle();
    expect(find.text('Viagem'), findsOneWidget);
  });

  testWidgets(
    'mantém o formulário aberto após conflito e aceita nova tentativa',
    (tester) async {
      final requests = <RequestOptions>[];
      ApiClient.dio.interceptors.insert(
        0,
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            final conflitante = requests.length == 1;
            final response = Response<Map<String, Object>>(
              requestOptions: options,
              statusCode: conflitante ? 409 : 201,
              data: conflitante
                  ? {
                      'error': {
                        'code': 'SCHEDULE_CONFLICT',
                        'message':
                            'Este horário coincide com um serviço na agenda.',
                      },
                    }
                  : {'data': {}},
            );
            if (conflitante) {
              handler.reject(
                DioException.badResponse(
                  statusCode: 409,
                  requestOptions: options,
                  response: response,
                ),
              );
            } else {
              handler.resolve(response);
            }
          },
        ),
      );
      DateTime? salvo;
      final inicio = DateTime(2026, 12, 19, 9);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    salvo = await showPersonalEventEditor(
                      context,
                      inicio: inicio,
                    );
                  },
                  child: const Text('Abrir agenda'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir agenda'));
      await tester.pumpAndSettle();
      expect(find.text('Lembrete'), findsOneWidget);
      expect(find.text('30 minutos antes'), findsOneWidget);

      final salvar = find.text('Salvar compromisso');
      await tester.ensureVisible(salvar);
      await tester.tap(salvar);
      await tester.pumpAndSettle();
      expect(find.text('Informe o título.'), findsOneWidget);
      expect(requests, isEmpty);

      final titulo = find.byType(TextFormField).first;
      await tester.ensureVisible(titulo);
      await tester.enterText(titulo, 'Consulta');
      await tester.ensureVisible(salvar);
      await tester.tap(salvar);
      await tester.pumpAndSettle();
      expect(
        find.text('Este horário coincide com um serviço na agenda.'),
        findsOneWidget,
      );
      expect(find.text('Consulta'), findsOneWidget);
      expect(salvo, isNull);

      await tester.ensureVisible(salvar);
      await tester.tap(salvar);
      await tester.pumpAndSettle();
      expect(salvo, inicio);
      expect(requests, hasLength(2));
      expect(requests.last.method, 'POST');
      expect(requests.last.path, '/schedule/events');
      expect(requests.last.data['titulo'], 'Consulta');
      expect(requests.last.data['inicio'], inicio.toUtc().toIso8601String());
    },
  );
}
