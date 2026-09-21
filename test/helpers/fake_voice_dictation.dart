import 'package:workin/core/speech/voice_dictation.dart';

class FakeVoiceDictation implements VoiceDictation {
  FakeVoiceDictation({
    this.partialText,
    this.finalText = '',
    this.error,
    this.completeImmediately = true,
  });

  final String? partialText;
  final String finalText;
  final String? error;
  final bool completeImmediately;

  bool listening = false;
  int startCount = 0;
  VoiceDoneListener? _onDone;

  @override
  bool get isListening => listening;

  @override
  Future<void> start({
    required VoicePartialListener onPartial,
    required VoiceDoneListener onDone,
    required VoiceErrorListener onError,
  }) async {
    startCount++;
    if (error != null) {
      onError(error!);
      return;
    }
    listening = true;
    _onDone = onDone;
    final spoken = partialText ?? finalText;
    if (spoken.isNotEmpty) onPartial(spoken);
    if (completeImmediately) {
      listening = false;
      _onDone = null;
      onDone(finalText);
    }
  }

  @override
  Future<void> stop() async {
    listening = false;
    final onDone = _onDone;
    _onDone = null;
    onDone?.call(finalText);
  }

  @override
  Future<void> cancel() async {
    listening = false;
    _onDone = null;
  }
}
