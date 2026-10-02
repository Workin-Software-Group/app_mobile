import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../models/order_model.dart';
import 'order_response_parser.dart';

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

Future<OrderModel> fetchOrderAfterPayment(String orderId) async {
  final res = await ApiClient.dio.get(
    '/orders/${Uri.encodeComponent(orderId)}',
  );
  return OrderModel.fromJson(parseOrderMap(res.data));
}
