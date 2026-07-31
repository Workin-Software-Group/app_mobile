import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../services/provider_response_parser.dart';

final providerProfileProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final res = await ApiClient.dio.get('/providers/me');
  return parseProviderMap(res.data);
});

final providerCategoriesProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final res = await ApiClient.dio.get('/categories');
  return parseProviderList(res.data, 'categories');
});
