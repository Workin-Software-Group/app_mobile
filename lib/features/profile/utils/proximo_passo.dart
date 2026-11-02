import '../../../core/widgets/workin_icon.dart';
import '../../auth/models/user_model.dart';

/// O que falta para o perfil ficar completo (card "próximo passo" do Perfil).
class ProximoPasso {
  const ProximoPasso({
    required this.percentual,
    required this.texto,
    required this.rota,
    required this.icone,
  });

  final int percentual;
  final String texto;
  final String rota;
  final WorkinIcons icone;
}

bool _vazio(String? s) => (s ?? '').trim().isEmpty;

/// Percentual: 20 pontos para nome, e-mail, telefone, foto e endereço
/// (cliente) ou verificação (prestador). `null` quando está tudo completo.
ProximoPasso? proximoPassoDoPerfil(
  UserModel user, {
  required bool isProvider,
  int? addressesCount,
}) {
  // Cliente com endereços ainda carregando (ou com erro): sem card, para não
  // pedir um endereço que a pessoa talvez já tenha.
  if (!isProvider && addressesCount == null) return null;
  final temEndereco = (addressesCount ?? 0) > 0;
  var pontos = 0;
  if (!_vazio(user.nome)) pontos += 20;
  if (!_vazio(user.email)) pontos += 20;
  if (!_vazio(user.telefone)) pontos += 20;
  if (!_vazio(user.fotoPerfil)) pontos += 20;
  if (isProvider ? user.isVerificado : temEndereco) pontos += 20;
  if (pontos >= 100) return null;

  final semTelefone = _vazio(user.telefone);
  final semFoto = _vazio(user.fotoPerfil);
  if (semTelefone || semFoto) {
    return ProximoPasso(
      percentual: pontos,
      texto: semTelefone && semFoto
          ? 'Adicione seu telefone e foto'
          : semTelefone
          ? 'Adicione seu telefone'
          : 'Adicione sua foto',
      rota: '/profile/edit',
      icone: WorkinIcons.usuario,
    );
  }
  if (!isProvider && !temEndereco) {
    return ProximoPasso(
      percentual: pontos,
      texto: 'Cadastre um endereço',
      rota: '/profile/addresses',
      icone: WorkinIcons.localizacao,
    );
  }
  if (isProvider && !user.isVerificado) {
    return ProximoPasso(
      percentual: pontos,
      texto: 'Verifique sua identidade',
      rota: '/onboarding/kyc',
      icone: WorkinIcons.documentoVerificado,
    );
  }
  return ProximoPasso(
    percentual: pontos,
    texto: 'Complete seus dados',
    rota: '/profile/edit',
    icone: WorkinIcons.usuario,
  );
}
