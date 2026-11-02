import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';

Future<void> patchOrderSchedule({
  required String orderId,
  required DateTime scheduledAt,
}) async {
  try {
    await ApiClient.dio.patch(
      '/orders/${Uri.encodeComponent(orderId)}/schedule',
      data: {'data_agendada': AppFormatters.toApiDateTime(scheduledAt)},
    );
  } on DioException catch (e) {
    throw ApiException.fromDio(e);
  }
}
