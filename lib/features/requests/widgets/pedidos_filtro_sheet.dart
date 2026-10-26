import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../discovery/widgets/estado_cidade_filtro.dart';
import '../filtro_solicitacoes.dart';

const _urgencias = <(String, String)>[
  ('', 'Todas'),
  ('ALTA', 'Urgente'),
  ('MEDIA', 'Média'),
  ('BAIXA', 'Baixa'),
];

Future<FiltroSolicitacoes?> showPedidosFiltroSheet({
  required BuildContext context,
  required FiltroSolicitacoes atual,
  required String estadoPadrao,
  String? cidadeDoCadastro,
}) {
  return showModalBottomSheet<FiltroSolicitacoes>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _PedidosFiltroSheet(
      atual: atual,
      estadoPadrao: estadoPadrao,
      cidadeDoCadastro: cidadeDoCadastro,
    ),
  );
}

class _PedidosFiltroSheet extends StatefulWidget {
  final FiltroSolicitacoes atual;
  final String estadoPadrao;
  final String? cidadeDoCadastro;

  const _PedidosFiltroSheet({
    required this.atual,
    required this.estadoPadrao,
    this.cidadeDoCadastro,
  });

  @override
  State<_PedidosFiltroSheet> createState() => _PedidosFiltroSheetState();
}

class _PedidosFiltroSheetState extends State<_PedidosFiltroSheet> {
  late final ValueNotifier<String> _urgencia;
  late final ValueNotifier<String> _estado;
  late final ValueNotifier<String> _cidade;

  @override
  void initState() {
    super.initState();
    _urgencia = ValueNotifier(widget.atual.urgencia);
    _estado = ValueNotifier(widget.atual.estado);
    _cidade = ValueNotifier(widget.atual.cidade);
  }

  @override
  void dispose() {
    _urgencia.dispose();
    _estado.dispose();
    _cidade.dispose();
    super.dispose();
  }

  void _limpar() {
    _urgencia.value = '';
    _estado.value = widget.estadoPadrao;
    _cidade.value = '';
  }

  void _aplicar() {
    Navigator.of(context).pop(
      FiltroSolicitacoes(
        urgencia: _urgencia.value,
        estado: _estado.value,
        cidade: _cidade.value,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inferior = MediaQuery.paddingOf(context).bottom;
    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      maxChildSize: 0.92,
      minChildSize: 0.45,
      builder: (context, scroll) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(
                children: [
                  const Text(
                    'Filtros',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _limpar,
                    child: const Text(
                      'Limpar',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                children: [
                  EstadoCidadeCampos(
                    estado: _estado,
                    cidade: _cidade,
                    estadoDoCadastro: widget.estadoPadrao,
                    cidadeDoCadastro: widget.cidadeDoCadastro,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'URGÊNCIA',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ValueListenableBuilder<String>(
                    valueListenable: _urgencia,
                    builder: (context, urgencia, _) => Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final opcao in _urgencias)
                          ChoiceChip(
                            label: Text(opcao.$2),
                            selected: urgencia == opcao.$1,
                            onSelected: (_) => _urgencia.value = opcao.$1,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, inferior + 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _aplicar,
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
          ],
        ),
      ),
    );
  }
}
