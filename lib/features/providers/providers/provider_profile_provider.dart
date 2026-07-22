import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

final providerProfileProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  try {
    final res = await ApiClient.dio.get('/providers/me');
    final data = res.data['data'] ?? res.data;
    if (data is Map) return Map<String, dynamic>.from(data);
  } catch (_) {
    return {};
  }

  return {};
});

final providerCategoriesProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  try {
    final res = await ApiClient.dio.get('/categories');
    final data = res.data['data'] ?? res.data;
    final list = data is Map
        ? data['categories'] ?? data['data'] ?? const []
        : data;
    if (list is List) {
      return list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
  } catch (_) {
    return [];
  }

  return [];
});
