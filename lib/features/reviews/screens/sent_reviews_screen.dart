import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../orders/models/order_model.dart';

final sentReviewsProvider = FutureProvider<List<SentReview>>((ref) async {
  final ordersResponse = await ApiClient.dio.get(
    '/orders',
    queryParameters: {'role': 'client', 'status': 'FINALIZADO', 'limit': 100},
  );
  final ordersData = ordersResponse.data['data'] ?? ordersResponse.data;
  final ordersList = ordersData is Map
      ? ordersData['orders'] ?? ordersData['data'] ?? []
      : ordersData;
  final orders = (ordersList as List<dynamic>)
      .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
      .toList();

  final reviews = <SentReview>[];
  for (final order in orders) {
    final reviewResponse = await ApiClient.dio.get(
      '/reviews/order/${order.id}',
    );
    final reviewData = reviewResponse.data['data'] ?? reviewResponse.data;
    final reviewList = reviewData is Map
        ? reviewData['reviews'] ?? reviewData['data'] ?? []
        : reviewData;
    for (final raw in reviewList as List<dynamic>) {
      final json = Map<String, dynamic>.from(raw as Map);
      if (json['tipo_avaliacao'] == 'CLIENTE_AVALIA_PRESTADOR') {
        reviews.add(SentReview.fromJson(json, order));
      }
    }
  }

  reviews.sort((a, b) {
    final aDate = a.criadoEm ?? DateTime.fromMillisecondsSinceEpoch(0);
    final bDate = b.criadoEm ?? DateTime.fromMillisecondsSinceEpoch(0);
    return bDate.compareTo(aDate);
  });
  return reviews;
});

class SentReviewsScreen extends ConsumerWidget {
  const SentReviewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(sentReviewsProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text(
          'Avaliacoes enviadas',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: reviewsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (e, _) => Center(
          child: ErrorState(
            subtitle: 'Nao conseguimos carregar suas avaliacoes agora.',
            errorCode: _errorCode(e),
            onRetry: () => ref.invalidate(sentReviewsProvider),
            onSupport: () {},
          ),
        ),
        data: (reviews) {
          if (reviews.isEmpty) {
            return EmptyState(
              type: EmptyStateType.orders,
              title: 'Nenhuma avaliacao enviada.',
              subtitle:
                  'Depois que voce finalizar e avaliar uma OS, ela aparece aqui.',
              buttonLabel: 'Ver minhas OS',
              onButton: () => context.push('/client/orders'),
            );
          }
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => ref.refresh(sentReviewsProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: reviews.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, index) =>
                  _SentReviewCard(review: reviews[index]),
            ),
          );
        },
      ),
    );
  }

  String _errorCode(Object error) {
    final text = error.toString().toUpperCase();
    if (text.contains('401')) return 'UNAUTHORIZED_401';
    if (text.contains('403')) return 'FORBIDDEN_403';
    if (text.contains('TIMEOUT')) return 'NETWORK_TIMEOUT_408';
    return 'REVIEWS_LOAD_ERROR';
  }
}

class SentReview {
  final String id;
  final int nota;
  final String? comentario;
  final DateTime? criadoEm;
  final OrderModel order;

  const SentReview({
    required this.id,
    required this.nota,
    this.comentario,
    this.criadoEm,
    required this.order,
  });

  factory SentReview.fromJson(Map<String, dynamic> json, OrderModel order) {
    return SentReview(
      id: json['id']?.toString() ?? '',
      nota: json['nota'] as int? ?? 0,
      comentario: json['comentario']?.toString(),
      criadoEm: json['criado_em'] != null
          ? DateTime.tryParse(json['criado_em'].toString())
          : null,
      order: order,
    );
  }
}

class _SentReviewCard extends StatelessWidget {
  final SentReview review;

  const _SentReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => context.push('/client/orders/${review.order.id}'),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      review.order.servicoTitulo ?? 'Servico avaliado',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textTertiary,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  ...List.generate(
                    5,
                    (index) => Icon(
                      index < review.nota
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 18,
                      color: index < review.nota
                          ? AppColors.primary
                          : AppColors.border,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${review.nota}/5',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              if ((review.comentario ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  review.comentario!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                [
                  review.order.codigoOs,
                  if (review.criadoEm != null)
                    AppFormatters.dateTime(review.criadoEm!),
                ].where((value) => value.isNotEmpty).join(' - '),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
