import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';

/// Push via FCM. Se o Firebase não estiver configurado no app (sem
/// google-services.json / GoogleService-Info.plist), tudo vira no-op.
class PushService {
  static bool _pronto = false;
  static String? _token;

  /// Chamar no main(), antes do runApp.
  static Future<void> init({required void Function() onAbrirNotificacao}) async {
    try {
      await Firebase.initializeApp();
      _pronto = true;
      FirebaseMessaging.onMessageOpenedApp.listen((_) => onAbrirNotificacao());
      FirebaseMessaging.instance.onTokenRefresh.listen(_enviar);
    } catch (e) {
      debugPrint('[Push] desativado: $e');
    }
  }

  /// Após login: pede permissão e registra o token do aparelho na conta atual.
  static Future<void> registrar() async {
    if (!_pronto) return;
    try {
      final m = FirebaseMessaging.instance;
      final permissao = await m.requestPermission();
      if (permissao.authorizationStatus == AuthorizationStatus.denied) return;
      final token = await m.getToken();
      if (token != null) await _enviar(token);
    } catch (e) {
      debugPrint('[Push] falha ao registrar: $e');
    }
  }

  /// Antes do logout (ainda autenticado): o aparelho deixa de receber push desta conta.
  static Future<void> desregistrar() async {
    final token = _token;
    if (!_pronto || token == null) return;
    try {
      await ApiClient.dio.delete(
        '/notifications/devices',
        queryParameters: {'token': token},
      );
    } catch (_) {}
    _token = null;
  }

  static Future<void> _enviar(String token) async {
    _token = token;
    try {
      await ApiClient.dio.post(
        '/notifications/devices',
        data: {'token': token, 'plataforma': defaultTargetPlatform.name},
      );
    } catch (e) {
      debugPrint('[Push] falha ao enviar token: $e');
    }
  }
}
