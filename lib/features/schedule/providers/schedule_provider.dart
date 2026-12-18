import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/data_api.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/services/home_response_parser.dart';
import '../../orders/models/order_model.dart';
import '../models/schedule_event.dart';

AsyncValue<List<ScheduleEvent>> combineScheduleEvents(
  AsyncValue<List<ScheduleEvent>> ordersAsync,
  AsyncValue<List<ScheduleEvent>> blocksAsync,
  DateTime start,
  DateTime endExclusive, {
  AsyncValue<List<ScheduleEvent>>? personalAsync,
  AsyncValue<List<ScheduleEvent>>? requestsAsync,
}) {
  final sources = [ordersAsync, blocksAsync, ?personalAsync, ?requestsAsync];
  if (sources.any((source) => !source.hasValue)) {
    for (final source in sources) {
      if (source.hasError) {
        return AsyncValue.error(source.error!, source.stackTrace!);
      }
    }
    return const AsyncValue.loading();
  }

  final events = [
    for (final source in sources)
      ...overlappingScheduleEvents(source.requireValue, start, endExclusive),
  ]..sort((a, b) => a.inicio.compareTo(b.inicio));

  return AsyncValue.data(events);
}

typedef ScheduleRange = ({DateTime start, DateTime end, bool isProvider});

final scheduleRangeProvider = Provider.autoDispose
    .family<AsyncValue<List<ScheduleEvent>>, ScheduleRange>((ref, range) {
      final blocksAsync = range.isProvider
          ? ref.watch(blocksProvider)
          : const AsyncValue<List<ScheduleEvent>>.data(<ScheduleEvent>[]);
      return combineScheduleEvents(
        ref.watch(scheduleOrdersProvider(range.isProvider)),
        blocksAsync,
        range.start,
        range.end,
        personalAsync: ref.watch(personalEventsFor(range.isProvider)),
        requestsAsync: range.isProvider
            ? null
            : ref.watch(clientRequestedEventsProvider),
      );
    });

final scheduleByDayProvider = Provider.autoDispose
    .family<AsyncValue<Map<DateTime, List<ScheduleEvent>>>, ScheduleRange>(
      (ref, range) => ref
          .watch(scheduleRangeProvider(range))
          .whenData(
            (events) =>
                groupEventsByDay(events, start: range.start, end: range.end),
          ),
    );

final _currentUserIdProvider = Provider<String?>(
  (ref) => ref.watch(currentUserProvider.select((user) => user?.id)),
);

final scheduleOrdersProvider = FutureProvider.family<List<ScheduleEvent>, bool>(
  (ref, isProvider) async {
    final userId = ref.watch(_currentUserIdProvider);
    if (userId == null) return const [];

    final res = await ApiClient.dio.get(
      '/orders',
      queryParameters: {
        'role': isProvider ? 'provider' : 'client',
        'status': [
          ScheduleStatus.agendado,
          ScheduleStatus.emAndamento,
          ScheduleStatus.aguardandoPagamento,
          if (isProvider) ScheduleStatus.pagamentoConfirmado,
        ].join(','),
        'limit': 100,
      },
    );
    return homeListFromPayload(res.data, 'orders')
        .map(OrderModel.fromJson)
        .where((order) => order.dataAgendada != null)
        .map(ScheduleEvent.fromOrder)
        .toList(growable: false);
  },
);

final blocksProvider = FutureProvider<List<ScheduleEvent>>((ref) async {
  final userId = ref.watch(_currentUserIdProvider);
  if (userId == null) return const [];

  final res = await ApiClient.dio.get('/schedule/blocks');
  return homeListFromPayload(res.data, 'blocks')
      .map((item) {
        final id = item['id']?.toString() ?? '';
        final inicio = dataDaApi(item['inicio']);
        final fim = dataDaApi(item['fim']);
        if (id.isEmpty || inicio == null || fim == null) return null;
        return ScheduleEvent.bloqueio(
          id: id,
          inicio: inicio.toLocal(),
          fim: fim.toLocal(),
        );
      })
      .whereType<ScheduleEvent>()
      .toList(growable: false);
});

String personalEventsPath(bool isProvider) =>
    isProvider ? '/schedule/events' : '/schedule/client/events';

Future<List<ScheduleEvent>> _loadCalendarEvents(
  String path, {
  required String status,
}) async {
  final Response<dynamic> res;
  try {
    res = await ApiClient.dio.get(path);
  } on DioException catch (e) {
    // A agenda de serviços continua acessível durante a atualização da API.
    if (e.response?.statusCode == 404) return const [];
    rethrow;
  }
  return homeListFromPayload(
        res.data,
        status == ScheduleStatus.solicitacao ? 'requests' : 'events',
      )
      .map((item) {
        final id = item['id']?.toString() ?? '';
        final titulo = item['titulo']?.toString().trim() ?? '';
        final diaInteiro = item['dia_inteiro'] == true;
        final dataAtendimento = diaInteiro
            ? DateTime.tryParse(item['data_atendimento']?.toString() ?? '')
            : null;
        final inicio = dataAtendimento ?? dataDaApi(item['inicio']);
        final fim = dataAtendimento == null
            ? dataDaApi(item['fim'])
            : addCalendarDays(dataAtendimento, 1);
        if (id.isEmpty ||
            titulo.isEmpty ||
            inicio == null ||
            fim == null ||
            !fim.isAfter(inicio)) {
          return null;
        }
        return ScheduleEvent(
          id: id,
          inicio: inicio.toLocal(),
          fim: fim.toLocal(),
          titulo: titulo,
          local: item['local'] as String?,
          descricao: item['descricao'] as String?,
          diaInteiro: diaInteiro,
          status: status,
        );
      })
      .whereType<ScheduleEvent>()
      .toList(growable: false);
}

final personalEventsProvider = FutureProvider<List<ScheduleEvent>>((ref) async {
  if (ref.watch(_currentUserIdProvider) == null) return const [];
  return _loadCalendarEvents(
    personalEventsPath(true),
    status: ScheduleStatus.pessoal,
  );
});

final clientPersonalEventsProvider = FutureProvider<List<ScheduleEvent>>((
  ref,
) async {
  if (ref.watch(_currentUserIdProvider) == null) return const [];
  return _loadCalendarEvents(
    personalEventsPath(false),
    status: ScheduleStatus.pessoal,
  );
});

FutureProvider<List<ScheduleEvent>> personalEventsFor(bool isProvider) =>
    isProvider ? personalEventsProvider : clientPersonalEventsProvider;

final clientRequestedEventsProvider = FutureProvider<List<ScheduleEvent>>((
  ref,
) async {
  if (ref.watch(_currentUserIdProvider) == null) return const [];
  return _loadCalendarEvents(
    '/schedule/requests',
    status: ScheduleStatus.solicitacao,
  );
});

final schedulableOrdersProvider = FutureProvider<List<OrderModel>>((ref) async {
  final userId = ref.watch(_currentUserIdProvider);
  if (userId == null) return const [];

  final res = await ApiClient.dio.get(
    '/orders',
    queryParameters: {
      'role': 'provider',
      'status': ScheduleStatus.pagamentoConfirmado,
      'limit': 50,
    },
  );
  return homeListFromPayload(
    res.data,
    'orders',
  ).map(OrderModel.fromJson).toList(growable: false);
});

void invalidateSchedule(WidgetRef ref) {
  _invalidateSchedule(ref.invalidate);
}

/// Recarrega os dados da agenda de acordo com o perfil em uso.
Future<void> refreshScheduleData(
  WidgetRef ref, {
  required bool isProvider,
}) async {
  invalidateSchedule(ref);
  final waits = <Future<Object?>>[
    ref.read(scheduleOrdersProvider(isProvider).future),
    ref.read(personalEventsFor(isProvider).future),
    if (!isProvider) ref.read(clientRequestedEventsProvider.future),
  ];
  if (isProvider) {
    waits.add(ref.read(blocksProvider.future));
  }
  await Future.wait(waits);
}

void invalidateScheduleContainer(ProviderContainer container) {
  _invalidateSchedule(container.invalidate);
}

void _invalidateSchedule(void Function(ProviderOrFamily) invalidate) {
  invalidate(scheduleOrdersProvider);
  invalidate(blocksProvider);
  invalidate(personalEventsProvider);
  invalidate(clientPersonalEventsProvider);
  invalidate(clientRequestedEventsProvider);
  invalidate(schedulableOrdersProvider);
}
