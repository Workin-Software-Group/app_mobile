import 'package:flutter/material.dart';

/// Fotos anexadas à solicitação, em carrossel horizontal. Toque abre ampliada.
class FotosSolicitacao extends StatelessWidget {
  const FotosSolicitacao({super.key, required this.fotos});

  final List<String> fotos;

  @override
  Widget build(BuildContext context) {
    if (fotos.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: SizedBox(
        height: 140,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: fotos.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, i) => GestureDetector(
            onTap: () => _ampliar(context, fotos[i]),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                fotos[i],
                width: 140,
                height: 140,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox(
                  width: 140,
                  height: 140,
                  child: Icon(Icons.broken_image_outlined),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _ampliar(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(12),
        child: InteractiveViewer(child: Image.network(url)),
      ),
    );
  }
}
