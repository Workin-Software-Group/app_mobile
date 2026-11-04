import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/categoria_icone.dart';
import '../../../core/widgets/workin_icon.dart';
import '../../discovery/providers/categorias_catalogo_provider.dart';

Future<void> abrirMaisCategorias({
  required BuildContext context,
  required List<String> categoriasVisiveis,
}) async {
  final escolhida = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => MaisCategoriasSheet(categoriasVisiveis: categoriasVisiveis),
  );
  if (escolhida == null || escolhida.isEmpty || !context.mounted) return;
  context.push('/search?categoria=${Uri.encodeQueryComponent(escolhida)}');
}

class MaisCategoriasSheet extends ConsumerStatefulWidget {
  final List<String> categoriasVisiveis;

  const MaisCategoriasSheet({super.key, required this.categoriasVisiveis});

  @override
  ConsumerState<MaisCategoriasSheet> createState() =>
      _MaisCategoriasSheetState();
}

class _MaisCategoriasSheetState extends ConsumerState<MaisCategoriasSheet> {
  late final ValueNotifier<String> _escolhida;

  @override
  void initState() {
    super.initState();
    _escolhida = ValueNotifier('');
  }

  @override
  void dispose() {
    _escolhida.dispose();
    super.dispose();
  }

  List<String> _restantes(List<String> catalogo) =>
      categoriasForaDaSelecao(catalogo, widget.categoriasVisiveis);

  void _aplicar() {
    final valor = _escolhida.value.trim();
    if (valor.isEmpty) return;
    Navigator.of(context).pop(valor);
  }

  @override
  Widget build(BuildContext context) {
    final catalogo = ref.watch(categoriasCatalogoProvider);
    final inferior = MediaQuery.paddingOf(context).bottom;
    final maxAltura = MediaQuery.sizeOf(context).height * 0.55;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Mais categorias',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxAltura),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                children: [
                  catalogo.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    ),
                    error: (_, _) => _ErroCategorias(
                      onRetry: () => ref.invalidate(categoriasCatalogoProvider),
                    ),
                    data: (todas) {
                      final restantes = _restantes(todas);
                      if (restantes.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            'Não há outras categorias para mostrar.',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'CATEGORIA',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textTertiary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ValueListenableBuilder<String>(
                            valueListenable: _escolhida,
                            builder: (context, escolhida, _) {
                              return Wrap(
                                key: ValueKey(
                                  'mais-categorias:${restantes.join('|')}',
                                ),
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final nome in restantes)
                                    _CategoriaBotao(
                                      key: Key('mais-categoria-$nome'),
                                      label: nome,
                                      selected:
                                          chaveDaCategoria(escolhida) ==
                                          chaveDaCategoria(nome),
                                      onTap: () {
                                        _escolhida.value =
                                            chaveDaCategoria(escolhida) ==
                                                chaveDaCategoria(nome)
                                            ? ''
                                            : nome;
                                      },
                                    ),
                                ],
                              );
                            },
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, inferior + 12),
              child: SizedBox(
                width: double.infinity,
                child: ValueListenableBuilder<String>(
                  valueListenable: _escolhida,
                  builder: (context, escolhida, _) => ElevatedButton(
                    onPressed: escolhida.trim().isEmpty ? null : _aplicar,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Aplicar',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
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

class _CategoriaBotao extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoriaBotao({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cor = selected ? Colors.white : AppColors.textPrimary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              WorkinIcon(iconeDaCategoria(label), size: 16, color: cor),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: cor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErroCategorias extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErroCategorias({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          'Não foi possível carregar as categorias.',
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
        TextButton(onPressed: onRetry, child: const Text('Tentar novamente')),
      ],
    );
  }
}
