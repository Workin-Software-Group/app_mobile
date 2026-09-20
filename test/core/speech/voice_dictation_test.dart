import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/speech/voice_dictation.dart';

void main() {
  test('explica permissão, rede e fala não reconhecida', () {
    expect(
      voiceDictationErrorMessage('error_permission'),
      'Permita o microfone para ditar a busca.',
    );
    expect(
      voiceDictationErrorMessage('error_permission_permanent'),
      'Permita o microfone nas configurações do aparelho para ditar a busca.',
    );
    expect(
      voiceDictationErrorMessage('recognizer_not_available'),
      'O reconhecimento de voz não está disponível neste aparelho.',
    );
    expect(
      voiceDictationErrorMessage('Speech recognition not available'),
      'O reconhecimento de voz não está disponível neste aparelho.',
    );
    expect(
      voiceDictationErrorMessage('error_network_timeout'),
      'Sem conexão para reconhecer a voz. Tente novamente.',
    );
    expect(
      voiceDictationErrorMessage('error_no_match'),
      'Não entendi o que foi dito. Tente falar novamente.',
    );
    expect(
      voiceDictationErrorMessage('error_busy'),
      'O reconhecimento de voz está ocupado. Tente em instantes.',
    );
    expect(
      voiceDictationErrorMessage('error_unknown'),
      'Não foi possível ditar agora. Tente novamente.',
    );
  });
}
