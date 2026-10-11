import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Cor da "mancha" gravada nos SVGs ilustrados (ver tool/icones/gerar_icones.py).
const Color kWorkinIconAccent = Color(0xFFD98CF0);

/// Ícones Workin. Ilustrados = traço + mancha; linha = só traço (controles).
/// Para criar um ícone: adicione-o em tool/icones/gerar_icones.py, rode o
/// script e inclua o valor aqui.
enum WorkinIcons {
  // ── Ilustrados ────────────────────────────────────────────────────────────
  agenda('ilustrados/agenda'),
  agendaConfirmada('ilustrados/agenda_confirmada'),
  ampulheta('ilustrados/ampulheta'),
  arCondicionado('ilustrados/ar_condicionado'),
  balanca('ilustrados/balanca'),
  cadeado('ilustrados/cadeado'),
  camera('ilustrados/camera'),
  cancelado('ilustrados/cancelado'),
  carteira('ilustrados/carteira'),
  casa('ilustrados/casa'),
  celular('ilustrados/celular'),
  chat('ilustrados/chat'),
  chaveiro('ilustrados/chaveiro'),
  check('ilustrados/check'),
  codigo('ilustrados/codigo'),
  conversa('ilustrados/conversa'),
  dedetizacao('ilustrados/dedetizacao'),
  documento('ilustrados/documento'),
  documentoVerificado('ilustrados/documento_verificado'),
  eletricista('ilustrados/eletricista'),
  email('ilustrados/email'),
  emailLido('ilustrados/email_lido'),
  emailNovo('ilustrados/email_novo'),
  encanador('ilustrados/encanador'),
  erro('ilustrados/erro'),
  escudo('ilustrados/escudo'),
  escudoAlerta('ilustrados/escudo_alerta'),
  estrela('ilustrados/estrela'),
  galeria('ilustrados/galeria'),
  ia('ilustrados/ia'),
  imagem('ilustrados/imagem'),
  imagemQuebrada('ilustrados/imagem_quebrada'),
  informatica('ilustrados/informatica'),
  jardineiro('ilustrados/jardineiro'),
  limpeza('ilustrados/limpeza'),
  localizacao('ilustrados/localizacao'),
  marceneiro('ilustrados/marceneiro'),
  mecanico('ilustrados/mecanico'),
  montador('ilustrados/montador'),
  mudancas('ilustrados/mudancas'),
  pedreiro('ilustrados/pedreiro'),
  pintor('ilustrados/pintor'),
  prancheta('ilustrados/prancheta'),
  premio('ilustrados/premio'),
  propostas('ilustrados/propostas'),
  raio('ilustrados/raio'),
  recibo('ilustrados/recibo'),
  redefinirSenha('ilustrados/redefinir_senha'),
  reparos('ilustrados/reparos'),
  seloVerificado('ilustrados/selo_verificado'),
  semConexao('ilustrados/sem_conexao'),
  sino('ilustrados/sino'),
  trofeu('ilustrados/trofeu'),
  usuario('ilustrados/usuario'),

  // ── Linha (controles) ─────────────────────────────────────────────────────
  atualizar('linha/atualizar'),
  avancar('linha/avancar'),
  buscar('linha/buscar'),
  chevronBaixo('linha/chevron_baixo'),
  chevronDireita('linha/chevron_direita'),
  chevronEsquerda('linha/chevron_esquerda'),
  confirmar('linha/confirmar'),
  editar('linha/editar'),
  enviado('linha/enviado'),
  enviar('linha/enviar'),
  estrelaCheia('linha/estrela_cheia'),
  estrelaMeia('linha/estrela_meia'),
  estrelaVazia('linha/estrela_vazia'),
  excluir('linha/excluir'),
  fechar('linha/fechar'),
  filtros('linha/filtros'),
  lido('linha/lido'),
  mais('linha/mais'),
  maisCirculo('linha/mais_circulo'),
  maisOpcoes('linha/mais_opcoes'),
  microfone('linha/microfone'),
  minhaLocalizacao('linha/minha_localizacao'),
  mostrar('linha/mostrar'),
  ocultar('linha/ocultar'),
  ponto('linha/ponto'),
  radioVazio('linha/radio_vazio'),
  remover('linha/remover'),
  sair('linha/sair'),
  setaBaixo('linha/seta_baixo'),
  setaCima('linha/seta_cima'),
  upload('linha/upload'),
  voltar('linha/voltar');

  const WorkinIcons(this.path);

  final String path;

  bool get isLinha => path.startsWith('linha/');

  String get asset => 'assets/icons/$path.svg';
}

/// Substitui a mancha ([kWorkinIconAccent]) por [accent]. Igualdade por cor,
/// porque o flutter_svg faz cache pelo loader (que inclui o mapper).
ColorMapper workinAccentMapper(Color accent) => _AccentMapper(accent);

class _AccentMapper extends ColorMapper {
  const _AccentMapper(this.accent);

  final Color accent;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) =>
      color.toARGB32() == kWorkinIconAccent.toARGB32() ? accent : color;

  @override
  bool operator ==(Object other) =>
      other is _AccentMapper && other.accent.toARGB32() == accent.toARGB32();

  @override
  int get hashCode => accent.toARGB32().hashCode;
}

/// Equivalente ao [Icon] para os [WorkinIcons]: herda tamanho, cor e
/// opacidade do [IconTheme] quando não informados.
class WorkinIcon extends StatelessWidget {
  const WorkinIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.accentColor,
    this.semanticLabel,
  });

  final WorkinIcons icon;

  /// Padrão: `IconTheme.of(context).size`, ou 24.
  final double? size;

  /// Cor do traço. Padrão: `IconTheme.of(context).color`.
  final Color? color;

  /// Cor da mancha (só nos ilustrados). Padrão: a do arquivo.
  /// Use `Colors.transparent` para esconder a mancha.
  final Color? accentColor;

  /// Texto para leitor de tela. Nulo = ícone decorativo.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final tamanho = size ?? theme.size ?? 24;
    var cor = color ?? theme.color ?? const Color(0xFF1A1A1A);
    final opacidade = theme.opacity ?? 1.0;
    if (opacidade != 1.0) cor = cor.withValues(alpha: cor.a * opacidade);

    final picture = SvgPicture.asset(
      icon.asset,
      width: tamanho,
      height: tamanho,
      theme: SvgTheme(currentColor: cor),
      colorMapper: accentColor == null ? null : workinAccentMapper(accentColor!),
      excludeFromSemantics: true,
    );

    if (semanticLabel == null) return ExcludeSemantics(child: picture);
    return Semantics(label: semanticLabel, image: true, child: picture);
  }
}
