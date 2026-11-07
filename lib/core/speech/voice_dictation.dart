import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

typedef VoicePartialListener = void Function(String text);
typedef VoiceDoneListener = void Function(String text);
typedef VoiceErrorListener = void Function(String message);

abstract class VoiceDictation {
  bool get isListening;

  Future<void> start({
    required VoicePartialListener onPartial,
    required VoiceDoneListener onDone,
    required VoiceErrorListener onError,
  });

  Future<void> stop();

  Future<void> cancel();
}

const voicePermissionSettingsHint =
    'Permita o microfone nas configurações do aparelho para ditar a busca.';

String voiceDictationErrorMessage(String errorMsg) {
  final normalized = errorMsg.toLowerCase();
  if (normalized.contains('recognizer') ||
      normalized.contains('not available') ||
      normalized.contains('unavailable') ||
      normalized.contains('not_available')) {
    return 'O reconhecimento de voz não está disponível neste aparelho.';
  }
  if (normalized.contains('permanent') || normalized.contains('disabled')) {
    return voicePermissionSettingsHint;
  }
  if (normalized.contains('permission') || normalized.contains('denied')) {
    return 'Permita o microfone para ditar a busca.';
  }
  if (normalized.contains('network') ||
      normalized.contains('server') ||
      normalized.contains('too_many_requests')) {
    return 'Sem conexão para reconhecer a voz. Tente novamente.';
  }
  if (normalized.contains('no_match') ||
      normalized.contains('speech_timeout') ||
      normalized.contains('retry') ||
      normalized.contains('audio') ||
      normalized.contains('language')) {
    return 'Não entendi o que foi dito. Tente falar novamente.';
  }
  if (normalized.contains('busy')) {
    return 'O reconhecimento de voz está ocupado. Tente em instantes.';
  }
  return 'Não foi possível ditar agora. Tente novamente.';
}

class DeviceVoiceDictation implements VoiceDictation {
  DeviceVoiceDictation({SpeechToText? speech})
    : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool _initialized = false;
  bool _listening = false;
  int _session = 0;
  String _lastWords = '';
  VoicePartialListener? _onPartial;
  VoiceDoneListener? _onDone;
  VoiceErrorListener? _onError;

  @override
  bool get isListening => _listening;

  @override
  Future<void> start({
    required VoicePartialListener onPartial,
    required VoiceDoneListener onDone,
    required VoiceErrorListener onError,
  }) async {
    if (_listening) return;
    _onPartial = onPartial;
    _onDone = onDone;
    _onError = onError;
    _lastWords = '';
    final session = ++_session;

    try {
      final blocked = await _ensureReady();
      if (session != _session) return;
      if (blocked != null) {
        _fail(blocked);
        return;
      }

      _listening = true;
      final localeId = await _localeId();
      if (session != _session) return;
      try {
        await _listen(session, localeId: localeId);
      } catch (_) {
        if (session != _session) return;
        await _listen(session);
      }
    } catch (error) {
      if (session != _session) return;
      _fail(_errorCode(error));
    }
  }

  Future<void> _listen(int session, {String? localeId}) {
    return _speech.listen(
      onResult: (result) {
        if (session != _session) return;
        final words = result.recognizedWords.trim();
        if (words.isNotEmpty) {
          _lastWords = words;
          _onPartial?.call(words);
        }
        if (result.finalResult) {
          _finish(words.trim().isNotEmpty ? words : _lastWords);
        }
      },
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
        listenMode: ListenMode.dictation,
        pauseFor: const Duration(seconds: 4),
        listenFor: const Duration(seconds: 25),
        localeId: localeId,
        autoPunctuation: true,
      ),
    );
  }

  @override
  Future<void> stop() async {
    if (!_listening) return;
    try {
      await _speech.stop();
    } catch (_) {
      _finish(_lastWords);
    }
  }

  @override
  Future<void> cancel() async {
    _session++;
    _listening = false;
    _onPartial = null;
    _onDone = null;
    _onError = null;
    try {
      await _speech.cancel();
    } catch (_) {
      /* Plugin may be unavailable in tests. */
    }
  }

  Future<String?> _ensureReady() async {
    final permissionError = await _requestMicPermission();
    if (permissionError != null) return permissionError;

    if (_initialized && _speech.isAvailable) return null;

    try {
      final ready = await _speech.initialize(
        onError: (error) {
          if (!_listening) return;
          _fail(error.errorMsg);
        },
        onStatus: (status) {
          if (status == SpeechToText.doneStatus && _listening) {
            _finish(_lastWords);
          }
        },
        options: [
          SpeechToText.androidNoBluetooth,
          SpeechToText.androidIntentLookup,
          SpeechToText.iosNoBluetooth,
        ],
      );
      _initialized = ready;
      if (ready) return null;
      final hasMic = await _speech.hasPermission;
      return hasMic ? 'recognizer_not_available' : 'error_permission';
    } catch (error) {
      _initialized = false;
      return _errorCode(error);
    }
  }

  Future<String?> _requestMicPermission() async {
    try {
      var microphone = await Permission.microphone.status;
      if (!microphone.isGranted) {
        if (microphone.isPermanentlyDenied) return 'error_permission_permanent';
        microphone = await Permission.microphone.request();
        if (microphone.isPermanentlyDenied) {
          return 'error_permission_permanent';
        }
        if (!microphone.isGranted) return 'error_permission';
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        var speech = await Permission.speech.status;
        if (!speech.isGranted && !speech.isLimited) {
          if (speech.isPermanentlyDenied) return 'error_permission_permanent';
          speech = await Permission.speech.request();
          if (speech.isPermanentlyDenied) return 'error_permission_permanent';
          if (!speech.isGranted && !speech.isLimited) {
            return 'error_permission';
          }
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<String?> _localeId() async {
    try {
      final locales = await _speech.locales();
      for (final locale in locales) {
        final id = locale.localeId.toLowerCase().replaceAll('-', '_');
        if (id == 'pt_br') return locale.localeId;
      }
      for (final locale in locales) {
        if (locale.localeId.toLowerCase().startsWith('pt')) {
          return locale.localeId;
        }
      }
    } catch (_) {
      /* Uses the system locale. */
    }
    return null;
  }

  String _errorCode(Object error) {
    final details = error is PlatformException
        ? '${error.code} ${error.message}'
        : error.toString();
    final normalized = details.toLowerCase();
    if (normalized.contains('recognizer') ||
        normalized.contains('not available') ||
        normalized.contains('unavailable')) {
      return 'recognizer_not_available';
    }
    if (normalized.contains('permission')) return 'error_permission';
    return 'error_unknown';
  }

  void _fail(String errorMsg) {
    final onError = _onError;
    if (onError == null) return;
    _session++;
    _listening = false;
    _onPartial = null;
    _onDone = null;
    _onError = null;
    onError(voiceDictationErrorMessage(errorMsg));
  }

  void _finish(String words) {
    if (!_listening) return;
    _session++;
    _listening = false;
    final onDone = _onDone;
    _onPartial = null;
    _onDone = null;
    _onError = null;
    onDone?.call(words.trim());
  }
}
