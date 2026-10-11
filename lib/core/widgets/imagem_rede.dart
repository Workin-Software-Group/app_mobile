import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../storage/secure_storage.dart';
import '../utils/midia_url.dart';
import 'workin_icon.dart';

class ImagemRede extends StatefulWidget {
  final String url;
  final BoxFit fit;
  final bool expandir;
  final Widget? placeholder;
  final Widget? erro;

  /// Largura, em pixels físicos, em que a imagem é decodificada na memória.
  final int? larguraCache;

  const ImagemRede({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.expandir = true,
    this.placeholder,
    this.erro,
    this.larguraCache,
  });

  @override
  State<ImagemRede> createState() => _ImagemRedeState();
}

class _ImagemRedeState extends State<ImagemRede> {
  Map<String, String> _cabecalhos = const {};
  bool _pronto = false;

  @override
  void initState() {
    super.initState();
    _prepararCabecalhos();
  }

  @override
  void didUpdateWidget(covariant ImagemRede oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _pronto = false;
      _cabecalhos = const {};
      _prepararCabecalhos();
    }
  }

  Future<void> _prepararCabecalhos() async {
    Map<String, String> cabecalhos = const {};
    if (ehUrlMesmaApi(widget.url)) {
      final token = await SecureStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        cabecalhos = {'Authorization': 'Bearer $token'};
      }
    }
    if (!mounted) return;
    setState(() {
      _cabecalhos = cabecalhos;
      _pronto = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final fallback = widget.placeholder ?? const _PlaceholderMidia();
    if (!_pronto) return fallback;

    final imagem = CachedNetworkImage(
      imageUrl: widget.url,
      httpHeaders: _cabecalhos.isEmpty ? null : _cabecalhos,
      fit: widget.fit,
      memCacheWidth: widget.larguraCache,
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      placeholder: (_, _) => fallback,
      errorWidget: (_, _, _) => widget.erro ?? const _ErroMidia(),
    );
    return widget.expandir ? SizedBox.expand(child: imagem) : imagem;
  }
}

class _PlaceholderMidia extends StatelessWidget {
  const _PlaceholderMidia();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.surfaceVariant,
      child: Center(
        child: WorkinIcon(WorkinIcons.imagem, color: AppColors.textSecondary),
      ),
    );
  }
}

class _ErroMidia extends StatelessWidget {
  const _ErroMidia();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.surfaceVariant,
      child: Center(
        child: WorkinIcon(
          WorkinIcons.imagemQuebrada,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
