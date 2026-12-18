import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workin/core/providers/kyc_status_provider.dart';
import 'package:workin/features/auth/models/user_model.dart';
import 'package:workin/features/auth/providers/auth_provider.dart';
import 'package:workin/features/notifications/widgets/notification_bell_icon.dart';
import 'package:workin/features/profile/screens/addresses_screen.dart';
import 'package:workin/features/profile/screens/profile_screen.dart';
import 'package:workin/features/requests/screens/requests_list_screen.dart';
import 'package:workin/features/reviews/screens/sent_reviews_screen.dart';

const _completo = UserModel(
  id: '1',
  nome: 'Ana Souza',
  email: 'ana@x.com',
  telefone: '11999999999',
  fotoPerfil: 'https://x/foto.jpg',
  tipoUsuario: 'CLIENTE',
);

Future<void> _montar(
  WidgetTester tester, {
  UserModel user = _completo,
  int enderecos = 1,
}) async {
  tester.view.physicalSize = const Size(390, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  PackageInfo.setMockInitialValues(
    appName: 'workin',
    packageName: 'br.com.workin',
    version: '1.2.3',
    buildNumber: '45',
    buildSignature: '',
  );
  final router = GoRouter(
    initialLocation: '/profile',
    routes: [
      GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
      GoRoute(
        path: '/profile/addresses',
        builder: (_, _) => const Text('tela-enderecos'),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWithValue(user),
        kycStatusProvider.overrideWith((ref) async => KycStatus.pendente),
        addressesProvider.overrideWith(
          (ref) async => List.generate(enderecos, (_) => _endereco()),
        ),
        sentReviewsProvider.overrideWith((ref) async => []),
        unreadNotificationsProvider.overrideWith((ref) async => 0),
        clientRequestsProvider.overrideWith((ref) async => []),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('cabeçalho, lista e versão; sem card quando completo', (
    tester,
  ) async {
    await _montar(tester);
    expect(find.text('Perfil'), findsOneWidget);
    expect(find.text('Ana Souza'), findsOneWidget);
    expect(find.text('Cliente'), findsOneWidget);
    expect(find.text('Dados pessoais'), findsOneWidget);
    expect(find.text('Meus endereços'), findsOneWidget);
    expect(find.text('Verificação KYC'), findsOneWidget);
    expect(find.text('Pendente'), findsOneWidget);
    expect(find.text('Sair'), findsOneWidget);
    expect(find.text('Versão 1.2.3 (45)'), findsOneWidget);
    expect(find.textContaining('% completo'), findsNothing);
  });

  testWidgets('card de próximo passo leva ao endereço', (tester) async {
    await _montar(tester, enderecos: 0);
    expect(find.text('Perfil 80% completo'), findsOneWidget);
    expect(find.text('Cadastre um endereço'), findsOneWidget);
    await tester.tap(find.text('Completar'));
    await tester.pumpAndSettle();
    expect(find.text('tela-enderecos'), findsOneWidget);
  });

  testWidgets('Sair abre a folha de confirmação; Cancelar não sai', (
    tester,
  ) async {
    await _montar(tester);
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    expect(find.text('Tem certeza que deseja sair?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Tem certeza que deseja sair?'), findsNothing);
    expect(find.text('Ana Souza'), findsOneWidget);
  });

}

AddressModel _endereco() => const AddressModel(
  id: 'e1',
  apelido: 'Casa',
  logradouro: 'Rua A',
  numero: '10',
  bairro: 'Centro',
  cidade: 'Araras',
  estado: 'SP',
  cep: '13600-000',
);
