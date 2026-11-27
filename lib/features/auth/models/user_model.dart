class UserModel {
  final String id;
  final String nome;
  final String email;
  final String? telefone;
  final String? cpf;
  final bool onboardingClienteConcluido;
  final String tipoUsuario;
  final bool isVerificado;
  final bool isPremium;
  final bool isAtivo;
  final String? fotoPerfil;
  final DateTime? ultimoLogin;
  final DateTime? criadoEm;
  final DateTime? senhaAlteradaEm;

  const UserModel({
    required this.id,
    required this.nome,
    required this.email,
    this.telefone,
    this.cpf,
    this.onboardingClienteConcluido = false,
    required this.tipoUsuario,
    this.isVerificado = false,
    this.isPremium = false,
    this.isAtivo = true,
    this.fotoPerfil,
    this.ultimoLogin,
    this.criadoEm,
    this.senhaAlteradaEm,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id']?.toString() ?? '',
    nome: json['nome']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    telefone: json['telefone']?.toString(),
    cpf: json['cpf']?.toString(),
    onboardingClienteConcluido: json['onboarding_cliente_concluido'] == true,
    tipoUsuario: json['tipo_usuario']?.toString() ?? 'CLIENTE',
    isVerificado: json['is_verificado'] == true,
    isPremium: json['is_premium'] == true,
    isAtivo: json['is_ativo'] != false,
    fotoPerfil: json['foto_perfil']?.toString(),
    ultimoLogin: _lerData(json['ultimo_login']),
    criadoEm: _lerData(json['criado_em']),
    senhaAlteradaEm: _lerData(json['senha_alterada_em']),
  );

  static DateTime? _lerData(Object? valor) {
    return valor is String ? DateTime.tryParse(valor) : null;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nome': nome,
    'email': email,
    'telefone': telefone,
    'cpf': cpf,
    'onboarding_cliente_concluido': onboardingClienteConcluido,
    'tipo_usuario': tipoUsuario,
    'is_verificado': isVerificado,
    'is_premium': isPremium,
    'is_ativo': isAtivo,
    'foto_perfil': fotoPerfil,
  };

  bool get isCliente => tipoUsuario == 'CLIENTE' || tipoUsuario == 'AMBOS';
  bool get isPrestador => tipoUsuario == 'PRESTADOR' || tipoUsuario == 'AMBOS';
  bool get isAmbos => tipoUsuario == 'AMBOS';

  String get initials {
    final partes = nome
        .trim()
        .split(RegExp(r'\s+'))
        .where((parte) => parte.isNotEmpty)
        .toList(growable: false);

    if (partes.isEmpty) return '';
    if (partes.length == 1) {
      final primeiroNome = partes.first;
      return primeiroNome
          .substring(0, primeiroNome.length.clamp(0, 2))
          .toUpperCase();
    }

    return '${partes.first[0]}${partes.last[0]}'.toUpperCase();
  }

  UserModel copyWith({
    String? nome,
    String? telefone,
    String? cpf,
    bool? onboardingClienteConcluido,
    String? fotoPerfil,
    bool? isVerificado,
    bool? isPremium,
    bool? isAtivo,
  }) => UserModel(
    id: id,
    nome: nome ?? this.nome,
    email: email,
    telefone: telefone ?? this.telefone,
    cpf: cpf ?? this.cpf,
    onboardingClienteConcluido:
        onboardingClienteConcluido ?? this.onboardingClienteConcluido,
    tipoUsuario: tipoUsuario,
    isVerificado: isVerificado ?? this.isVerificado,
    isPremium: isPremium ?? this.isPremium,
    isAtivo: isAtivo ?? this.isAtivo,
    fotoPerfil: fotoPerfil ?? this.fotoPerfil,
    ultimoLogin: ultimoLogin,
    criadoEm: criadoEm,
    senhaAlteradaEm: senhaAlteradaEm,
  );
}
