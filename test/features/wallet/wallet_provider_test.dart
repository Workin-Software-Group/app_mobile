import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/network/api_client.dart';
import 'package:workin/features/auth/models/user_model.dart';
import 'package:workin/features/auth/providers/auth_provider.dart';
import 'package:workin/features/wallet/screens/wallet_screen.dart';

void main() {
  test('carteira recarrega quando outro usuário entra', () async {
    ApiClient.reset();
    addTearDown(ApiClient.reset);
    var saldo = 100.0;
    ApiClient.dio.interceptors
      ..clear()
      ..add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {
                'data': {'saldo': saldo, 'saldo_bloqueado': 0},
              },
            ),
          ),
        ),
      );

    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.listen(walletProvider, (_, _) {});
    container
        .read(authProvider.notifier)
        .updateUser(
          const UserModel(
            id: 'a',
            nome: 'A',
            email: 'a@x.com',
            tipoUsuario: 'PRESTADOR',
          ),
        );
    expect((await container.read(walletProvider.future)).saldo, 100);

    saldo = 7;
    container
        .read(authProvider.notifier)
        .updateUser(
          const UserModel(
            id: 'b',
            nome: 'B',
            email: 'b@x.com',
            tipoUsuario: 'PRESTADOR',
          ),
        );
    expect((await container.read(walletProvider.future)).saldo, 7);
  });
}
