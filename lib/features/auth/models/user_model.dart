class UserModel {
  final String id;
  final String nome;
  final String email;
  final String? telefone;
  final String? cpf;
  final String tipoUsuario;
  final bool isVerificado;
  final bool isAtivo;
  final String? fotoPerfil;
  final DateTime? ultimoLogin;
  final DateTime? criadoEm;

  const UserModel({
    required this.id,
    required this.nome,
    required this.email,
    this.telefone,
    this.cpf,
    required this.tipoUsuario,
    this.isVerificado = false,
    this.isAtivo = true,
    this.fotoPerfil,
    this.ultimoLogin,
    this.criadoEm,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id'] ?? '',
    nome: json['nome'] ?? '',
    email: json['email'] ?? '',
    telefone: json['telefone'],
    cpf: json['cpf'],
    tipoUsuario: json['tipo_usuario'] ?? 'CLIENTE',
    isVerificado: json['is_verificado'] ?? false,
    isAtivo: json['is_ativo'] ?? true,
    fotoPerfil: json['foto_perfil'],
    ultimoLogin: json['ultimo_login'] != null ? DateTime.tryParse(json['ultimo_login']) : null,
    criadoEm: json['criado_em'] != null ? DateTime.tryParse(json['criado_em']) : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nome': nome,
    'email': email,
    'telefone': telefone,
    'cpf': cpf,
    'tipo_usuario': tipoUsuario,
    'is_verificado': isVerificado,
    'is_ativo': isAtivo,
    'foto_perfil': fotoPerfil,
  };

  bool get isCliente => tipoUsuario == 'CLIENTE' || tipoUsuario == 'AMBOS';
  bool get isPrestador => tipoUsuario == 'PRESTADOR' || tipoUsuario == 'AMBOS';
  bool get isAmbos => tipoUsuario == 'AMBOS';

  String get initials {
    final parts = nome.trim().split(' ');
    if (parts.length >= 2) return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    return nome.substring(0, nome.length.clamp(0, 2)).toUpperCase();
  }

  UserModel copyWith({
    String? nome,
    String? telefone,
    String? cpf,
    String? fotoPerfil,
    bool? isVerificado,
    bool? isAtivo,
  }) => UserModel(
    id: id,
    nome: nome ?? this.nome,
    email: email,
    telefone: telefone ?? this.telefone,
    cpf: cpf ?? this.cpf,
    tipoUsuario: tipoUsuario,
    isVerificado: isVerificado ?? this.isVerificado,
    isAtivo: isAtivo ?? this.isAtivo,
    fotoPerfil: fotoPerfil ?? this.fotoPerfil,
    ultimoLogin: ultimoLogin,
    criadoEm: criadoEm,
  );
}
