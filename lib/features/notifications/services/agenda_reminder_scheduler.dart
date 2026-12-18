import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../auth/providers/auth_provider.dart';
import '../../schedule/models/schedule_event.dart';
import '../../schedule/providers/schedule_provider.dart';
import '../models/notificacao_prefs.dart';
import '../providers/lembretes_agenda_provider.dart';
import '../providers/notificacao_prefs_provider.dart';

const _canalId = 'agenda_lembretes';
const _canalNome = 'Lembretes da agenda';

class AgendaReminderScheduler {
  AgendaReminderScheduler({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static final instance = AgendaReminderScheduler();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _pronto = false;
  void Function(bool isProvider)? _onAbrirAgenda;

  Future<void> init({required void Function(bool isProvider) onAbrirAgenda}) async {
    _onAbrirAgenda = onAbrirAgenda;
    try {
      tzdata.initializeTimeZones();
      const darwin = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      final ok = await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: darwin,
          macOS: darwin,
        ),
        onDidReceiveNotificationResponse: _aoTocar,
      );
      _pronto = ok ?? true;
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              _canalId,
              _canalNome,
              description: 'Avisos de compromissos e serviços próximos',
              importance: Importance.high,
            ),
          );
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) {
        _aoTocar(launch!.notificationResponse);
      }
    } catch (e) {
      debugPrint('[Lembrete] init: $e');
    }
  }

  Future<bool> pedirPermissao() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        return await ios.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      return true;
    } catch (_) {
      return true;
    }
  }

  Future<void> cancelar() async {
    if (!_pronto) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('[Lembrete] cancelar: $e');
    }
  }

  Future<void> agendar({
    required Iterable<ScheduleEvent> eventos,
    required Map<String, int> minutosPorEvento,
    required bool notificacoesHabilitadas,
    required bool isProvider,
    DateTime? agora,
  }) async {
    if (!_pronto) return;
    try {
      await _plugin.cancelAll();
      if (!notificacoesHabilitadas) return;
      final lembretes = montarLembretesAgenda(
        eventos: eventos,
        minutosPorEvento: minutosPorEvento,
        agora: agora ?? DateTime.now(),
        isProvider: isProvider,
      );
      const detalhes = NotificationDetails(
        android: AndroidNotificationDetails(
          _canalId,
          _canalNome,
          channelDescription: 'Avisos de compromissos e serviços próximos',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      );
      for (final lembrete in lembretes) {
        await _plugin.zonedSchedule(
          id: lembrete.id,
          scheduledDate: tz.TZDateTime.from(lembrete.quando, tz.UTC),
          notificationDetails: detalhes,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: lembrete.titulo,
          body: lembrete.corpo,
          payload: lembrete.payload,
        );
      }
    } catch (e) {
      debugPrint('[Lembrete] agendar: $e');
    }
  }

  void _aoTocar(NotificationResponse? resposta) {
    final payload = resposta?.payload;
    if (payload == 'provider') _onAbrirAgenda?.call(true);
    if (payload == 'client') _onAbrirAgenda?.call(false);
  }
}

final agendaReminderSyncProvider = FutureProvider<void>((ref) async {
  final auth = ref.watch(authProvider);
  final prefs = ref.watch(notificacaoPrefsProvider);
  final minutosPorEvento = ref.watch(lembretesAgendaProvider);
  if (!auth.isAuthenticated) {
    await AgendaReminderScheduler.instance.cancelar();
    return;
  }
  final isProvider = auth.activeRole == 'PRESTADOR';
  if (!prefs.habilitadas) {
    await AgendaReminderScheduler.instance.cancelar();
    return;
  }
  final eventos = [
    ...await ref.watch(scheduleOrdersProvider(isProvider).future),
    ...await ref.watch(personalEventsFor(isProvider).future),
    if (!isProvider) ...await ref.watch(clientRequestedEventsProvider.future),
  ];
  await AgendaReminderScheduler.instance.agendar(
    eventos: eventos,
    minutosPorEvento: minutosPorEvento,
    notificacoesHabilitadas: prefs.habilitadas,
    isProvider: isProvider,
  );
});
