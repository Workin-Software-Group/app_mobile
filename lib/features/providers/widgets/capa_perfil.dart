import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/midia_url.dart';
import '../../../core/widgets/foto_com_selos.dart';
import '../../../core/widgets/imagem_rede.dart';
import '../../profile/services/foto_perfil_service.dart';
import '../providers/provider_profile_provider.dart';

const double _alturaFaixa = 132;
const double _raioFoto = 34;
const double _bordaFoto = 3;
const double _diametroFoto = (_raioFoto + _bordaFoto) * 2;

String? fotoCapaDe(Map<String, dynamic>? dados) {
  final texto = dados?['foto_capa']?.toString().trim();
  if (texto == null || texto.isEmpty) return null;
  return texto;
}

void mostrarFotoCapa(BuildContext context, String url) {
  final resolvida = resolverUrlMidia(url);
  if (resolvida == null) return;
  showDialog<void>(
    context: context,
    barrierColor: Colors.black,
    builder: (_) => _VisualizadorCapa(url: resolvida),
  );
}

/// Faixa de capa com a foto do perfil por cima, no estilo do cabeçalho enviado.
class CabecalhoCapaPerfil extends StatelessWidget {
  final String nome;
  final String? fotoPerfil;
  final String? fotoCapa;
  final Uint8List? previaCapa;
  final bool verificado;
  final bool premium;
  final Color corFundo;
  final double reservaTopo;
  final double margem;
  final double paddingInferior;
  final BorderRadius raioCapa;
  final VoidCallback? aoTocarFoto;
  final VoidCallback? aoTocarCapa;
  final String? rotuloCapa;
  final String? rotuloVazio;
  final Widget? acaoCapa;
  final Widget? acaoFoto;
  final Widget? abaixoDoNome;

  const CabecalhoCapaPerfil({
    super.key,
    required this.nome,
    required this.corFundo,
    this.fotoPerfil,
    this.fotoCapa,
    this.previaCapa,
    this.verificado = false,
    this.premium = false,
    this.reservaTopo = 0,
    this.margem = 0,
    this.paddingInferior = 0,
    this.raioCapa = const BorderRadius.all(Radius.circular(16)),
    this.aoTocarFoto,
    this.aoTocarCapa,
    this.rotuloCapa,
    this.rotuloVazio,
    this.acaoCapa,
    this.acaoFoto,
    this.abaixoDoNome,
  });

  @override
  Widget build(BuildContext context) {
    final url = resolverUrlMidia(fotoCapa);
    final temImagem = previaCapa != null || url != null;
    final faixa = reservaTopo + _alturaFaixa;
    final largura = _larguraCache(context);

    Widget capa = _FaixaCapa(
      url: url,
      previa: previaCapa,
      corFundo: corFundo,
      raio: raioCapa,
      larguraCache: largura,
      rotuloVazio: rotuloVazio,
      desenhaBorda: !temImagem && raioCapa != BorderRadius.zero,
    );
    if (aoTocarCapa != null) {
      capa = Semantics(
        button: true,
        container: true,
        label: rotuloCapa ?? 'Ampliar capa do perfil',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: aoTocarCapa,
          child: capa,
        ),
      );
    }

    final nomeFoto = nome.isEmpty ? 'P' : nome;
    Widget foto = DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(_bordaFoto),
        child: FotoComSelos(
          nome: nomeFoto,
          fotoUrl: fotoPerfil,
          radius: _raioFoto,
          verificado: verificado,
          premium: premium,
          verificadoAEsquerda: acaoFoto != null,
        ),
      ),
    );
    if (aoTocarFoto != null) {
      final rotulo = [
        'Ver capa do perfil',
        if (verificado) 'Identidade verificada',
        if (premium) 'Assinante premium',
      ].join('. ');
      foto = Semantics(
        button: true,
        label: rotulo,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: aoTocarFoto,
          child: foto,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: faixa + _diametroFoto / 2,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(top: 0, left: 0, right: 0, height: faixa, child: capa),
              if (acaoCapa != null)
                Positioned(top: reservaTopo + 12, right: 12, child: acaoCapa!),
              Positioned(
                left: margem,
                top: faixa - _diametroFoto / 2,
                child: SizedBox(
                  width: _diametroFoto,
                  height: _diametroFoto,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      foto,
                      if (acaoFoto != null)
                        Positioned(right: 0, bottom: 0, child: acaoFoto!),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(margem, 10, margem, paddingInferior),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      nome,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                  ),
                  if (verificado)
                    const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: _SeloVerificado(),
                    ),
                ],
              ),
              if (abaixoDoNome != null) ...[
                const SizedBox(height: 4),
                abaixoDoNome!,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Texto ao lado do nome: o selo da foto sozinho não diz que a conta passou no KYC.
class _SeloVerificado extends StatelessWidget {
  const _SeloVerificado();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Conta verificada',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(999),
        ),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          child: Text(
            'Verificado',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

class BotaoSobreCapa extends StatelessWidget {
  final String tooltip;
  final bool sobreFoto;
  final VoidCallback onPressed;
  final IconData icone;

  const BotaoSobreCapa({
    super.key,
    required this.tooltip,
    required this.sobreFoto,
    required this.onPressed,
    required this.icone,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icone),
      style: IconButton.styleFrom(
        backgroundColor: sobreFoto
            ? Colors.black.withValues(alpha: 0.45)
            : Colors.transparent,
        foregroundColor: sobreFoto ? Colors.white : AppColors.textPrimary,
        shape: const CircleBorder(),
      ),
    );
  }
}

class EditorCapaProfissional extends ConsumerStatefulWidget {
  final String nome;
  final String? fotoPerfil;
  final String? fotoCapa;
  final bool verificado;
  final bool premium;
  final Color corFundo;
  final VoidCallback aoEditarFoto;
  final Widget? abaixoDoNome;

  const EditorCapaProfissional({
    super.key,
    required this.nome,
    required this.corFundo,
    required this.aoEditarFoto,
    this.fotoPerfil,
    this.fotoCapa,
    this.verificado = false,
    this.premium = false,
    this.abaixoDoNome,
  });

  @override
  ConsumerState<EditorCapaProfissional> createState() =>
      _EditorCapaProfissionalState();
}

class _EditorCapaProfissionalState
    extends ConsumerState<EditorCapaProfissional> {
  Uint8List? _previa;
  bool _enviando = false;
  bool _confirmou = false;
  String? _capaConfirmada;

  @override
  void didUpdateWidget(covariant EditorCapaProfissional oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fotoCapa != widget.fotoCapa) {
      _confirmou = false;
      _previa = null;
    }
  }

  String? get _urlExibida {
    if (_confirmou) return _capaConfirmada;
    final texto = widget.fotoCapa?.trim();
    if (texto == null || texto.isEmpty) return null;
    return texto;
  }

  void _aviso(String mensagem, {bool erro = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensagem),
        backgroundColor: erro ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _abrirOpcoes() async {
    if (_enviando) return;
    final temCapa = _urlExibida != null;
    final opcao = await showModalBottomSheet<_OpcaoCapa>(
      context: context,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (temCapa)
              ListTile(
                leading: const Icon(Icons.open_in_full_rounded),
                title: const Text('Ver capa'),
                onTap: () => Navigator.pop(context, _OpcaoCapa.ver),
              ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Escolher da galeria'),
              onTap: () => Navigator.pop(context, _OpcaoCapa.galeria),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tirar foto'),
              onTap: () => Navigator.pop(context, _OpcaoCapa.camera),
            ),
            if (temCapa)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: AppColors.error,
                ),
                title: const Text('Remover capa'),
                onTap: () => Navigator.pop(context, _OpcaoCapa.remover),
              ),
          ],
        ),
      ),
    );
    if (!mounted || opcao == null) return;
    switch (opcao) {
      case _OpcaoCapa.ver:
        final url = _urlExibida;
        if (url != null) mostrarFotoCapa(context, url);
      case _OpcaoCapa.galeria:
        await _escolher(ImageSource.gallery);
      case _OpcaoCapa.camera:
        await _escolher(ImageSource.camera);
      case _OpcaoCapa.remover:
        await _remover();
    }
  }

  Future<void> _escolher(ImageSource origem) async {
    late final Uint8List bytes;
    late final String nomeArquivo;
    try {
      final foto = await ImagePicker().pickImage(
        source: origem,
        maxWidth: 1600,
        imageQuality: 82,
      );
      if (foto == null || !mounted) return;
      bytes = await foto.readAsBytes();
      nomeArquivo = foto.name.isNotEmpty ? foto.name : 'capa.jpg';
    } catch (_) {
      if (mounted) _aviso('Não foi possível acessar a foto.', erro: true);
      return;
    }
    if (!mounted || bytes.isEmpty) return;
    try {
      final publicar = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Usar esta capa?'),
          content: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 16 / 7,
              child: Image.memory(
                bytes,
                fit: BoxFit.cover,
                cacheWidth: 800,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Publicar'),
            ),
          ],
        ),
      );
      if (publicar != true || !mounted) return;
      setState(() {
        _previa = bytes;
        _enviando = true;
      });
      final enviada = await enviarFotoPerfil(bytes, nomeArquivo);
      final gravada = await _gravar(enviada, esperavaUrl: true);
      if (!mounted) return;
      setState(() {
        _previa = null;
        _enviando = false;
        _confirmou = true;
        _capaConfirmada = gravada;
      });
      ref.invalidate(providerProfileProvider);
      _aviso('Capa atualizada.');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _previa = null;
        _enviando = false;
      });
      _aviso('Não foi possível salvar a capa.', erro: true);
    }
  }

  Future<void> _remover() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover capa?'),
        content: const Text('Ela deixa de aparecer no seu perfil público.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    setState(() => _enviando = true);
    try {
      await _gravar('', esperavaUrl: false);
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _previa = null;
        _confirmou = true;
        _capaConfirmada = null;
      });
      ref.invalidate(providerProfileProvider);
      _aviso('Capa removida.');
    } catch (_) {
      if (!mounted) return;
      setState(() => _enviando = false);
      _aviso('Não foi possível remover a capa.', erro: true);
    }
  }

  Future<String?> _gravar(String valor, {required bool esperavaUrl}) async {
    final resposta = await ApiClient.dio.put(
      '/providers/me',
      data: {'foto_capa': valor},
    );
    final corpo = resposta.data;
    final dados = corpo is Map ? corpo['data'] ?? corpo : null;
    if (dados is! Map || !dados.containsKey('foto_capa')) {
      throw const FormatException('Capa não foi salva.');
    }
    final texto = dados['foto_capa']?.toString().trim();
    final url = (texto == null || texto.isEmpty) ? null : texto;
    if (esperavaUrl && url == null) {
      throw const FormatException('Capa não foi salva.');
    }
    if (!esperavaUrl && url != null) {
      throw const FormatException('Capa não foi removida.');
    }
    return url;
  }

  @override
  Widget build(BuildContext context) {
    final url = _urlExibida;
    return CabecalhoCapaPerfil(
      nome: widget.nome,
      fotoPerfil: widget.fotoPerfil,
      fotoCapa: url,
      previaCapa: _previa,
      verificado: widget.verificado,
      premium: widget.premium,
      corFundo: widget.corFundo,
      rotuloVazio: 'Adicionar capa',
      rotuloCapa: url == null && _previa == null
          ? 'Adicionar capa'
          : 'Opções da capa',
      aoTocarCapa: _abrirOpcoes,
      aoTocarFoto: url == null ? null : () => mostrarFotoCapa(context, url),
      acaoCapa: _BotaoCapa(enviando: _enviando, aoTocar: _abrirOpcoes),
      acaoFoto: Tooltip(
        message: 'Alterar foto de perfil',
        child: GestureDetector(
          onTap: widget.aoEditarFoto,
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: AppColors.dark,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: const Icon(
              Icons.camera_alt_outlined,
              size: 13,
              color: Colors.white,
            ),
          ),
        ),
      ),
      abaixoDoNome: widget.abaixoDoNome,
    );
  }
}

class _BotaoCapa extends StatelessWidget {
  final bool enviando;
  final VoidCallback aoTocar;

  const _BotaoCapa({required this.enviando, required this.aoTocar});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Alterar capa',
      child: Material(
        color: const Color(0x73000000),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enviando ? null : aoTocar,
          child: SizedBox(
            width: 36,
            height: 36,
            child: enviando
                ? const Padding(
                    padding: EdgeInsets.all(10),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(
                    Icons.photo_camera_outlined,
                    size: 18,
                    color: Colors.white,
                  ),
          ),
        ),
      ),
    );
  }
}

class _FaixaCapa extends StatelessWidget {
  final String? url;
  final Uint8List? previa;
  final Color corFundo;
  final BorderRadius raio;
  final int larguraCache;
  final String? rotuloVazio;
  final bool desenhaBorda;

  const _FaixaCapa({
    required this.url,
    required this.previa,
    required this.corFundo,
    required this.raio,
    required this.larguraCache,
    required this.rotuloVazio,
    required this.desenhaBorda,
  });

  @override
  Widget build(BuildContext context) {
    final temImagem = previa != null || url != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: raio,
        border: desenhaBorda ? Border.all(color: AppColors.border) : null,
      ),
      child: ClipRRect(
        borderRadius: raio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (previa != null)
              SizedBox.expand(
                child: Image.memory(
                  previa!,
                  fit: BoxFit.cover,
                  cacheWidth: larguraCache,
                  filterQuality: FilterQuality.medium,
                  gaplessPlayback: true,
                ),
              )
            else if (url != null)
              ImagemRede(url: url!, larguraCache: larguraCache)
            else if (rotuloVazio != null)
              ExcludeSemantics(
                child: Align(
                  alignment: const Alignment(0, -0.25),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.image_outlined,
                        color: AppColors.textTertiary,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        rotuloVazio!,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (temImagem)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: const Alignment(0, 0.35),
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, corFundo],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _VisualizadorCapa extends StatelessWidget {
  final String url;

  const _VisualizadorCapa({required this.url});

  @override
  Widget build(BuildContext context) {
    final largura = _larguraCache(context);
    return Dialog(
      insetPadding: EdgeInsets.zero,
      backgroundColor: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: Center(
              child: ImagemRede(
                url: url,
                fit: BoxFit.contain,
                expandir: false,
                larguraCache: largura,
                placeholder: const Center(
                  child: Icon(Icons.image_outlined, color: Colors.white70),
                ),
                erro: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white70,
                      size: 42,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Não foi possível abrir esta foto.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 8,
            right: 12,
            child: IconButton.filled(
              tooltip: 'Fechar foto',
              onPressed: () => Navigator.of(context).pop(),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: .62),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
        ],
      ),
    );
  }
}

enum _OpcaoCapa { ver, galeria, camera, remover }

int _larguraCache(BuildContext context) {
  final largura =
      MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context);
  return largura.clamp(1, 1600).round();
}
