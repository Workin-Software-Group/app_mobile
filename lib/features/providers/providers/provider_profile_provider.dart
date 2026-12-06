import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../auth/providers/auth_provider.dart';
import '../services/provider_response_parser.dart';

final providerProfileProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final usuarioId = ref.watch(currentUserProvider.select((user) => user?.id));
  if (usuarioId == null) return const {};
  final res = await ApiClient.dio.get('/providers/me');
  return parseProviderMap(res.data);
});

final providerCategoriesProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final res = await ApiClient.dio.get('/categories');
  return parseProviderList(res.data, 'categories');
});

final professionalServicesProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) async {
    final profile = await ref.watch(providerProfileProvider.future);
    final providerId = profile['id']?.toString();
    final embedded = _mapList(profile['servicos'] ?? profile['services']);
    try {
      final res = await ApiClient.dio.get(
        '/services',
        queryParameters: {
          if (providerId != null && providerId.isNotEmpty)
            'prestador_id': providerId,
        },
      );
      return parseProviderList(res.data, 'services');
    } catch (_) {
      if (embedded.isNotEmpty) return embedded;
      rethrow;
    }
  },
);

final professionalCertificatesProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String?>((ref, usuarioId) async {
      final usuarioAtualId = ref.watch(
        currentUserProvider.select((user) => user?.id),
      );
      if (usuarioId == null || usuarioId != usuarioAtualId) return const [];
      final res = await ApiClient.dio.get('/certificados/me');
      return parseProviderList(res.data, 'certificados');
    });

final professionalPortfolioProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
      final profile = await ref.watch(providerProfileProvider.future);
      final providerId = profile['id']?.toString();
      if (providerId == null || providerId.isEmpty) return const [];
      final embedded = _mapList(profile['portfolio'] ?? profile['midias']);
      try {
        final res = await ApiClient.dio.get('/portfolio/$providerId');
        return parseProviderList(res.data, 'portfolio');
      } catch (_) {
        if (embedded.isNotEmpty) return embedded;
        rethrow;
      }
    });

final professionalReviewsProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final profile = await ref.watch(providerProfileProvider.future);
  final providerId = profile['id']?.toString();
  if (providerId == null || providerId.isEmpty) {
    return const {'reviews': [], 'summary': {}};
  }
  try {
    final res = await ApiClient.dio.get('/reviews/provider/$providerId');
    final raw = res.data is Map ? res.data['data'] ?? res.data : res.data;
    if (raw is Map) {
      final normalized = Map<String, dynamic>.from(raw);
      normalized['reviews'] ??= raw['avaliacoes'] ?? raw['items'] ?? const [];
      normalized['summary'] ??= raw['resumo'] ?? const {};
      return normalized;
    }
    final reviews = raw is List ? raw : const [];
    return {
      'reviews': reviews,
      'summary': {'total': reviews.length},
    };
  } catch (_) {
    final reviews = _mapList(profile['avaliacoes'] ?? profile['reviews']);
    if (reviews.isNotEmpty) {
      return {
        'reviews': reviews,
        'summary': {
          'total': profile['total_avaliacoes'] ?? reviews.length,
          'media': profile['avaliacao'] ?? profile['media_avaliacao'] ?? 0,
        },
      };
    }
    rethrow;
  }
});

List<Map<String, dynamic>> _mapList(Object? value) => value is List
    ? value
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(growable: false)
    : const [];
