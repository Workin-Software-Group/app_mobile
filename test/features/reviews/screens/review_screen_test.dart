import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workin/core/constants/app_theme.dart';
import 'package:workin/core/network/api_client.dart';
import 'package:workin/features/reviews/screens/review_screen.dart';

void main() {
  testWidgets('envia a estrela escolhida e o comentário', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ApiClient.reset();
    Map<String, dynamic>? enviado;
    ApiClient.dio.interceptors.clear();
    ApiClient.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          enviado = Map<String, dynamic>.from(options.data as Map);
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 201,
              data: {'data': {}},
            ),
          );
        },
      ),
    );
    addTearDown(ApiClient.reset);
    final router = GoRouter(
      initialLocation: '/review',
      routes: [
        GoRoute(
          path: '/review',
          builder: (_, _) => const ReviewScreen(
            ordemServicoId: 'ordem-teste',
            prestadorNome: 'Profissional',
            titulo: 'Visita técnica',
            codigoOs: 'DEMO-01',
          ),
        ),
        GoRoute(
          path: '/client',
          builder: (_, _) => const Scaffold(body: Text('Início')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nota-3')));
    await tester.pumpAndSettle();
    expect(find.text('Bom'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Avaliação de demonstração');
    await tester.tap(find.text('Enviar avaliação'));
    await tester.pumpAndSettle();
    expect(enviado, {
      'ordem_servico_id': 'ordem-teste',
      'nota': 3,
      'comentario': 'Avaliação de demonstração',
    });
    expect(find.text('Início'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
