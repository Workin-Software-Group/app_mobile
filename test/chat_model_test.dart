import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/chat/models/chat_model.dart';

void main() {
  group('ChatModel', () {
    test('normaliza tipos recebidos e impede contagem negativa', () {
      final chat = ChatModel.fromJson({
        'id': 10,
        'ordem_servico_id': 20,
        'codigo_os': 30,
        'unread_count': -2,
        'ultima_mensagem_em': '2026-07-28T14:00:00Z',
      });

      expect(chat.id, '10');
      expect(chat.ordemServicoId, '20');
      expect(chat.codigoOs, '30');
      expect(chat.unreadCount, 0);
      expect(chat.ultimaMensagemEm, DateTime.utc(2026, 7, 28, 14));
    });
  });

  group('MessageModel', () {
    test('identifica o remetente atual sem confiar em tipos dinâmicos', () {
      final mensagem = MessageModel.fromJson({
        'id': 1,
        'remetente_id': 42,
        'mensagem': 123,
        'visualizada': true,
        'criado_em': '2026-07-28T14:05:00Z',
      }, '42');

      expect(mensagem.id, '1');
      expect(mensagem.mensagem, '123');
      expect(mensagem.isMe, isTrue);
      expect(mensagem.visualizada, isTrue);
    });

    test('lê mensagem aninhada e lista em mensagens', () {
      final lista = mensagensDaResposta({
        'data': {
          'mensagens': [
            {
              'uuid': 'abc',
              'usuario_id': 7,
              'texto': 'Oi',
              'created_at': '2026-07-28T14:05:00Z',
            },
          ],
        },
      }, '7');

      expect(lista, hasLength(1));
      expect(lista.single.mensagem, 'Oi');
      expect(lista.single.isMe, isTrue);
    });
  });
}
