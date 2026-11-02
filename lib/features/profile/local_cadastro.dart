import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/unidades_federativas.dart';
import 'screens/addresses_screen.dart';

class LocalCadastro {
  final String estado;
  final String cidade;
  final String bairro;

  const LocalCadastro({
    required this.estado,
    required this.cidade,
    this.bairro = '',
  });
}

LocalCadastro? localDoCadastro(List<AddressModel> enderecos) {
  if (enderecos.isEmpty) return null;
  var escolhido = enderecos.first;
  for (final endereco in enderecos) {
    if (endereco.isPrincipal) {
      escolhido = endereco;
      break;
    }
  }
  final estado = normalizarUf(escolhido.estado);
  final cidade = escolhido.cidade.trim();
  if (estado == null || cidade.isEmpty) return null;
  return LocalCadastro(
    estado: estado,
    cidade: cidade,
    bairro: escolhido.bairro.trim(),
  );
}

final localCadastroProvider = FutureProvider<LocalCadastro?>((ref) async {
  final enderecos = await ref.watch(addressesProvider.future);
  return localDoCadastro(enderecos);
});
