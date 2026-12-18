import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'request_response_parser.dart';

final requestScheduleCheckProvider = FutureProvider.autoDispose
    .family<({bool disponivel, String? mensagem}), String>((ref, id) async {
      final response = await ApiClient.dio.get(
        '/requests/${Uri.encodeComponent(id)}/schedule-check',
      );
      final dados = parseRequestMap(response.data);
      return (
        disponivel: dados['disponivel'] == true,
        mensagem: dados['mensagem'] as String?,
      );
    });
