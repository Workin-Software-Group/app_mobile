import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/services/home_response_parser.dart';
import '../../orders/models/order_model.dart';
import '../models/schedule_event.dart';

AsyncValue<List<ScheduleEvent>> combineScheduleEvents(
  AsyncValue<List<ScheduleEvent>> ordersAsync,
  AsyncValue<List<ScheduleEvent>> blocksAsync,
  DateTime start,
  DateTime endExclusive,
) {
  if (!ordersAsync.hasValue || !blocksAsync.hasValue) {
    if (ordersAsync.hasError) {
      return AsyncValue.error(ordersAsync.error!, ordersAsync.stackTrace!);
    }
    if (blocksAsync.hasError) {
      return AsyncValue.error(blocksAsync.error!, blocksAsync.stackTrace!);
    }
    return const AsyncValue.loading();
  }

  bool inRange(ScheduleEvent event) =>
      event.fim.isAfter(start) && event.inicio.isBefore(endExclusive);

  final events = [
    ...(ordersAsync.value ?? const <ScheduleEvent>[]).where(inRange),
    ...(blocksAsync.value ?? const <ScheduleEvent>[]).where(inRange),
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
      );
    });

final scheduleByDayProvider = Provider.autoDispose
    .family<AsyncValue<Map<DateTime, List<ScheduleEvent>>>, ScheduleRange>(
      (ref, range) =>
          ref.watch(scheduleRangeProvider(range)).whenData(groupEventsByDay),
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
        'status': '${ScheduleStatus.agendado},${ScheduleStatus.emAndamento}',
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
        final inicio = DateTime.tryParse(item['inicio']?.toString() ?? '');
        final fim = DateTime.tryParse(item['fim']?.toString() ?? '');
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

void invalidateScheduleContainer(ProviderContainer container) {
  _invalidateSchedule(container.invalidate);
}

void _invalidateSchedule(void Function(ProviderOrFamily) invalidate) {
  invalidate(scheduleOrdersProvider);
  invalidate(blocksProvider);
  invalidate(schedulableOrdersProvider);
}
