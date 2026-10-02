import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/order_model.dart';
import '../services/order_response_parser.dart';

final orderDetailProvider = FutureProvider.family<OrderModel, String>((
  ref,
  id,
) async {
  final safeId = Uri.encodeComponent(id);
  final res = await ApiClient.dio.get('/orders/$safeId');
  return OrderModel.fromJson(parseOrderMap(res.data));
});
