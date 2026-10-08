import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/chat/models/chat_model.dart';
import 'package:workin/features/chat/screens/chat_screen.dart';

MessageModel _mensagem(
  String id,
  String texto,
  int minuto, {
  bool isMe = true,
}) {
  return MessageModel(
    id: id,
    remetenteId: isMe ? 'eu' : 'outro',
    mensagem: texto,
    visualizada: false,
    criadoEm: DateTime(2026, 1, 1, 10, minuto),
    isMe: isMe,
  );
}

void main() {
  test('ordena por data e remove duplicadas pelo id', () {
    final historico = [
      _mensagem('2', 'tudo bem?', 2, isMe: false),
      _mensagem('1', 'oi', 1),
    ];
    final locais = [_mensagem('2', 'tudo bem?', 2, isMe: false)];

    final resultado = combinarMensagens(historico, locais);

    expect(resultado.map((m) => m.id), ['1', '2']);
  });

  test('esconde a pendente quando a confirmada com o mesmo texto chega', () {
    final historico = [_mensagem('10', 'enviada', 5)];
    final locais = [
      _mensagem('local-1', 'enviada', 5),
      _mensagem('local-2', 'ainda enviando', 6),
    ];

    final resultado = combinarMensagens(historico, locais);

    expect(resultado.map((m) => m.id), ['10', 'local-2']);
  });
}
