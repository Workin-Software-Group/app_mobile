import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/verify_email_screen.dart';
import '../../features/auth/screens/role_selection_screen.dart';
import '../../features/home/screens/client_home_screen.dart';
import '../../features/home/screens/provider_home_screen.dart';
import '../../features/discovery/models/provider_model.dart';
import '../../features/discovery/screens/ai_recommendations_screen.dart';
import '../../features/discovery/screens/provider_profile_screen.dart';
import '../../features/orders/screens/orders_list_screen.dart';
import '../../features/orders/screens/order_detail_screen.dart';
import '../../features/proposals/screens/negotiation_screen.dart';
import '../../features/chat/screens/chats_list_screen.dart';
import '../../features/chat/screens/chat_screen.dart';
import '../../features/wallet/screens/pix_key_screen.dart';
import '../../features/wallet/screens/wallet_screen.dart';
import '../../features/wallet/screens/withdraw_screen.dart';
import '../../features/wallet/screens/withdrawal_detail_screen.dart';
import '../../features/notifications/screens/notifications_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/profile/screens/edit_profile_screen.dart';
import '../../features/profile/screens/addresses_screen.dart';
import '../../features/profile/screens/alterar_senha_screen.dart';
import '../../features/profile/screens/security_screen.dart';
import '../../features/profile/screens/platform_settings_screen.dart';
import '../../features/profile/screens/central_ajuda_screen.dart';
import '../../features/profile/screens/client_basic_profile_screen.dart';
import '../../features/profile/screens/client_public_profile_screen.dart';
import '../../features/providers/screens/certificados_screen.dart';
import '../../features/providers/screens/professional_profile_screen.dart';
import '../../features/providers/screens/provider_documents_screen.dart';
import '../../features/requests/screens/create_request_screen.dart';
import '../../features/requests/screens/request_detail_screen.dart';
import '../../features/requests/screens/requests_list_screen.dart';
import '../../features/requests/screens/provider_requests_screen.dart';
import '../../features/requests/screens/provider_request_detail_screen.dart';
import '../../features/orders/screens/payment_screen.dart';
import '../../features/reviews/screens/review_screen.dart';
import '../../features/reviews/screens/sent_reviews_screen.dart';
import '../../features/disputes/screens/dispute_detail_screen.dart';
import '../../features/disputes/screens/open_dispute_screen.dart';
import '../../features/disputes/screens/disputes_list_screen.dart';
import '../utils/navegacao.dart';
import '../widgets/success_animation.dart';
import '../widgets/app_shell.dart';
import '../../features/discovery/screens/search_screen.dart';
import '../debug/icon_gallery_screen.dart';
import '_kyc_screen_placeholder.dart';
import '../../features/schedule/screens/schedule_screen.dart' as sched;
import 'route_observers.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: kDebugMode,
    observers: [appRouteObserver],
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      if (kDebugMode)
        GoRoute(
          path: '/debug/icones',
          builder: (_, _) => const IconGalleryScreen(),
        ),
      GoRoute(
        path: '/register',
        builder: (_, state) => RegisterScreen(
          nomePreenchido: state.uri.queryParameters['nome'],
          emailPreenchido: state.uri.queryParameters['email'],
          cadastroGoogle: state.uri.queryParameters['from_google'] == '1',
        ),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/verify-email',
        builder: (_, state) =>
            VerifyEmailScreen(email: state.uri.queryParameters['email'] ?? ''),
      ),
      GoRoute(
        path: '/role-selection',
        builder: (_, _) => const RoleSelectionScreen(),
      ),

      // Client shell
      ShellRoute(
        builder: (_, _, child) => ClientShell(child: child),
        routes: [
          GoRoute(path: '/client', builder: (_, _) => const ClientHomeScreen()),
          GoRoute(
            path: '/search',
            builder: (_, state) => SearchScreen(
              initialQuery: state.uri.queryParameters['q'],
              initialCategory: state.uri.queryParameters['categoria'],
              openAiOnStart: state.uri.queryParameters['ia'] == '1',
              openFiltersOnStart: state.uri.queryParameters['filters'] == '1',
            ),
          ),
          GoRoute(
            path: '/client/orders',
            builder: (_, _) => const OrdersListScreen(isProvider: false),
          ),
          GoRoute(
            path: '/client/requests',
            builder: (_, _) => const RequestsListScreen(),
            routes: [
              GoRoute(
                path: 'new',
                builder: (_, state) => CreateRequestScreen(
                  prestadorId: state.uri.queryParameters['prestadorId'],
                  prestadorNome: state.uri.queryParameters['prestadorNome'],
                  servicoTitulo: state.uri.queryParameters['servicoTitulo'],
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/messages',
            builder: (_, _) => const ChatsListScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (_, _) => const ProfileScreen(isProvider: false),
          ),
        ],
      ),

      // Provider shell
      ShellRoute(
        builder: (_, _, child) => ProviderShell(child: child),
        routes: [
          GoRoute(
            path: '/provider',
            builder: (_, _) => const ProviderHomeScreen(),
          ),
          GoRoute(
            path: '/provider/requests',
            builder: (_, _) => const ProviderRequestsScreen(),
          ),
          GoRoute(
            path: '/provider/orders',
            builder: (_, _) => const OrdersListScreen(isProvider: true),
          ),
          GoRoute(
            path: '/provider/messages',
            builder: (_, _) => const ChatsListScreen(souPrestador: true),
          ),
          GoRoute(
            path: '/provider/profile',
            builder: (_, _) => const ProfileScreen(isProvider: true),
          ),
        ],
      ),

      // Shared routes (no shell)
      GoRoute(
        path: '/create-request',
        builder: (_, state) => CreateRequestScreen(
          categoriasNomes:
              state.uri.queryParametersAll['categoriaNome'] ?? const [],
          prestadorId: state.uri.queryParameters['prestadorId'],
          prestadorNome: state.uri.queryParameters['prestadorNome'],
          servicoTitulo: state.uri.queryParameters['servicoTitulo'],
          dataAtendimento: DateTime.tryParse(
            state.uri.queryParameters['dataAtendimento'] ?? '',
          ),
          horaAtendimento: state.uri.queryParameters['horaAtendimento'],
        ),
      ),
      GoRoute(
        path: '/ai-recommendations',
        builder: (_, state) => AiRecommendationsScreen(
          providers: state.extra is List<ProviderModel>
              ? state.extra! as List<ProviderModel>
              : const [],
          query: state.uri.queryParameters['q'],
        ),
      ),
      GoRoute(
        path: '/providers/:id',
        builder: (_, state) =>
            ProviderProfileScreen(providerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/clients/:id',
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return ClientPublicProfileScreen(
            clienteId: state.pathParameters['id']!,
            nomeInicial: extra?['nome'] as String?,
            fotoInicial: extra?['foto'] as String?,
          );
        },
      ),
      // Detalhes fora do shell: abertos por push de rotas fora dele
      // (ex.: notificações), igual às rotas de OS.
      GoRoute(
        path: '/client/requests/:id',
        builder: (_, state) =>
            RequestDetailScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/provider/requests/:id',
        builder: (_, state) =>
            ProviderRequestDetailScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/client/orders/:id',
        builder: (_, state) => OrderDetailScreen(
          orderId: state.pathParameters['id']!,
          isProvider: false,
        ),
      ),
      GoRoute(
        path: '/provider/orders/:id',
        builder: (_, state) => OrderDetailScreen(
          orderId: state.pathParameters['id']!,
          isProvider: true,
        ),
      ),
      GoRoute(
        path: '/proposals/:id/negotiate',
        builder: (_, state) => NegotiationScreen(
          proposalId: state.pathParameters['id']!,
          requestTitle: state.uri.queryParameters['title'] ?? 'Negociação',
          isClient: state.uri.queryParameters['role'] != 'provider',
        ),
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return ChatScreen(
            chatId: state.pathParameters['id']!,
            otherName: extra?['otherName'] ?? 'Usuário',
            otherPhoto: extra?['otherPhoto'],
            codigoOs: extra?['codigoOs'] ?? '',
            souPrestador: extra?['souPrestador'] as bool?,
          );
        },
      ),
      GoRoute(path: '/wallet', builder: (_, _) => const WalletScreen()),
      GoRoute(
        path: '/wallet/withdraw',
        builder: (_, _) => const WithdrawScreen(),
      ),
      GoRoute(path: '/wallet/pix-key', builder: (_, _) => const PixKeyScreen()),
      GoRoute(
        path: '/wallet/withdrawals/:id',
        builder: (_, state) =>
            WithdrawalDetailScreen(withdrawalId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/payment/:orderId',
        builder: (_, state) =>
            PaymentScreen(orderId: state.pathParameters['orderId']!),
      ),
      GoRoute(
        path: '/review/:ordemId',
        builder: (_, state) => ReviewScreen(
          ordemServicoId: state.pathParameters['ordemId']!,
          prestadorNome:
              state.uri.queryParameters['prestadorNome'] ?? 'Prestador',
          prestadorFoto: state.uri.queryParameters['prestadorFoto'],
          titulo: state.uri.queryParameters['titulo'] ?? 'Serviço',
          codigoOs: state.uri.queryParameters['codigoOs'] ?? '',
        ),
      ),
      GoRoute(
        path: '/profile/reviews',
        builder: (_, _) => const SentReviewsScreen(),
      ),
      GoRoute(
        path: '/client/schedule',
        builder: (_, state) => sched.ScheduleScreen(
          isProvider: false,
          initialDate: DateTime.tryParse(
            state.uri.queryParameters['data'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/provider/schedule',
        builder: (_, state) => sched.ScheduleScreen(
          initialDate: DateTime.tryParse(
            state.uri.queryParameters['data'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/disputes/:id',
        builder: (_, state) =>
            DisputeDetailScreen(disputeId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/disputes', builder: (_, _) => const DisputesListScreen()),
      GoRoute(
        path: '/open-dispute/:osId',
        builder: (_, state) => OpenDisputeScreen(
          ordemServicoId: state.pathParameters['osId']!,
          codigoOs: state.uri.queryParameters['codigoOs'] ?? '',
          valorOs: state.uri.queryParameters['valor'] ?? '0',
          prestadorNome:
              state.uri.queryParameters['prestadorNome'] ?? 'Prestador',
          prestadorFoto: state.uri.queryParameters['prestadorFoto'],
        ),
      ),
      GoRoute(
        path: '/profile/edit',
        builder: (_, _) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/onboarding/client-basic-profile',
        builder: (_, _) => const ClientBasicProfileScreen(),
      ),
      GoRoute(
        path: '/provider/professional-profile',
        builder: (_, _) => const ProfessionalProfileScreen(),
      ),
      GoRoute(
        path: '/provider/professional-profile/prices',
        builder: (_, _) => const ProfessionalPricesScreen(),
      ),
      GoRoute(
        path: '/provider/professional-profile/portfolio',
        builder: (_, _) => const ProfessionalPortfolioScreen(),
      ),
      GoRoute(
        path: '/provider/professional-profile/certificates',
        builder: (_, _) => const CertificadosScreen(),
      ),
      GoRoute(
        path: '/provider/professional-profile/reviews',
        builder: (_, _) => const ProfessionalReviewsScreen(),
      ),
      GoRoute(
        path: '/provider/professional-profile/onboarding',
        builder: (_, _) => const ProfessionalProfileScreen(isOnboarding: true),
      ),
      GoRoute(
        path: '/provider/documents/onboarding',
        builder: (_, _) => const ProviderDocumentsScreen(),
      ),
      GoRoute(
        path: '/profile/addresses',
        builder: (_, _) => const AddressesScreen(),
      ),
      GoRoute(
        path: '/profile/security',
        builder: (_, _) => const SecurityScreen(),
      ),
      GoRoute(
        path: '/profile/security/password',
        builder: (_, _) => const AlterarSenhaScreen(),
      ),
      GoRoute(
        path: '/profile/help',
        builder: (_, _) => const CentralAjudaScreen(),
      ),
      GoRoute(
        path: '/profile/platform-settings',
        builder: (_, _) => const PlatformSettingsScreen(),
      ),
      GoRoute(
        path: '/onboarding/kyc',
        builder: (_, _) => const KycPlaceholderScreen(),
      ),
      GoRoute(
        path: '/payment-success',
        builder: (ctx, state) {
          final orderId = state.uri.queryParameters['orderId'];
          return SuccessScreen(
            title: 'Pagamento confirmado!',
            subtitle:
                'Seu agendamento está confirmado. O valor fica protegido até '
                'você aprovar o serviço.',
            buttonLabel: 'Ver minha OS →',
            onButton: () => orderId == null || orderId.isEmpty
                ? ctx.go('/client/orders')
                : ctx.go('/client/orders/${Uri.encodeComponent(orderId)}'),
            onBack: () => voltar(ctx, fallback: '/client/orders'),
          );
        },
      ),
    ],
    errorBuilder: (_, state) => Scaffold(
      body: Center(child: Text('Página não encontrada: ${state.uri}')),
    ),
  );
});
