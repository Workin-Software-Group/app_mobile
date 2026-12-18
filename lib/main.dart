import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/constants/app_theme.dart';
import 'core/router/app_router.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/notifications/services/agenda_reminder_scheduler.dart';
import 'features/notifications/services/push_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR', null);
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  final container = ProviderContainer();
  // Toque na notificação com o app em segundo plano abre a lista (app fechado: abre normalmente).
  await PushService.init(
    onAbrirNotificacao: () {
      if (container.read(isAuthenticatedProvider)) {
        container.read(routerProvider).push('/notifications');
      }
    },
  );
  await AgendaReminderScheduler.instance.init(
    onAbrirAgenda: (isProvider) {
      if (container.read(isAuthenticatedProvider)) {
        container
            .read(routerProvider)
            .go(isProvider ? '/provider/schedule' : '/client/schedule');
      }
    },
  );
  runApp(UncontrolledProviderScope(container: container, child: const WorkinApp()));
}

class WorkinApp extends ConsumerWidget {
  const WorkinApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(agendaReminderSyncProvider, (_, _) {});
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'Workin',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.noScaling),
          child: child!,
        );
      },
    );
  }
}
