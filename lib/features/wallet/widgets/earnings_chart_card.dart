import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../services/wallet_earnings.dart';
import '../services/wallet_service.dart';

final periodoGanhosProvider = StateProvider<PeriodoGanhos>(
  (ref) => PeriodoGanhos.mes,
);

final quantidadeDiasGanhosProvider = StateProvider<int>((ref) => 7);

/// Opções do seletor, no formato curto da referência (D / 30D / M / A).
enum _OpcaoFiltro {
  seteDias('7D', PeriodoGanhos.dia, 7),
  trintaDias('30D', PeriodoGanhos.dia, 30),
  mes('M', PeriodoGanhos.mes, null),
  ano('A', PeriodoGanhos.ano, null);

  const _OpcaoFiltro(this.rotulo, this.periodo, this.dias);

  final String rotulo;
  final PeriodoGanhos periodo;
  final int? dias;
}

class EarningsChartCard extends ConsumerWidget {
  const EarningsChartCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periodo = ref.watch(periodoGanhosProvider);
    final quantidadeDias = ref.watch(quantidadeDiasGanhosProvider);
    final movimentosAsync = ref.watch(movementsProvider);

    final selecionada = _OpcaoFiltro.values.firstWhere(
      (opcao) =>
          opcao.periodo == periodo &&
          (opcao.dias == null || opcao.dias == quantidadeDias),
      orElse: () => _OpcaoFiltro.mes,
    );

    return movimentosAsync.when(
      loading: () => const _CardShell(child: _LoadingChart()),
      error: (_, _) => const _CardShell(
        child: Text(
          'Não foi possível carregar seus ganhos.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
      ),
      data: (movimentos) {
        final resumo = calcularResumoGanhos(
          movimentos,
          periodo,
          null,
          quantidadeDias,
        );

        return _CardShell(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Total de ganhos',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  if (resumo.variacaoPercentual != null)
                    _BadgeVariacao(percentual: resumo.variacaoPercentual!),
                ],
              ),
              const SizedBox(height: 6),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.14),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: FittedBox(
                  key: ValueKey('${selecionada.name}-${resumo.total}'),
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    AppFormatters.currency(resumo.total),
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                child: Text(
                  resumo.rotuloPeriodo,
                  key: ValueKey(resumo.rotuloPeriodo),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textTertiary,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _SeletorPeriodo(
                selecionada: selecionada,
                onChanged: (opcao) {
                  ref.read(periodoGanhosProvider.notifier).state =
                      opcao.periodo;
                  if (opcao.dias != null) {
                    ref.read(quantidadeDiasGanhosProvider.notifier).state =
                        opcao.dias!;
                  }
                },
              ),
              const SizedBox(height: 18),
              _GraficoGanhos(
                key: ValueKey(selecionada.name),
                barras: resumo.barras,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CardShell extends StatelessWidget {
  final Widget child;

  const _CardShell({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _BadgeVariacao extends StatelessWidget {
  final double percentual;

  const _BadgeVariacao({required this.percentual});

  @override
  Widget build(BuildContext context) {
    final positivo = percentual >= 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: positivo ? AppColors.successLight : AppColors.errorLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            positivo ? Icons.trending_up_rounded : Icons.trending_down_rounded,
            size: 13,
            color: positivo ? AppColors.success : AppColors.error,
          ),
          const SizedBox(width: 4),
          Text(
            '${positivo ? '+' : ''}${percentual.toStringAsFixed(0)}%',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: positivo ? AppColors.success : AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
}

class _SeletorPeriodo extends StatelessWidget {
  final _OpcaoFiltro selecionada;
  final ValueChanged<_OpcaoFiltro> onChanged;

  const _SeletorPeriodo({
    required this.selecionada,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final opcao in _OpcaoFiltro.values) ...[
          Expanded(
            child: _PilulaPeriodo(
              rotulo: opcao.rotulo,
              ativa: opcao == selecionada,
              onTap: () => onChanged(opcao),
            ),
          ),
          if (opcao != _OpcaoFiltro.values.last) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class _PilulaPeriodo extends StatelessWidget {
  final String rotulo;
  final bool ativa;
  final VoidCallback onTap;

  const _PilulaPeriodo({
    required this.rotulo,
    required this.ativa,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ativa ? AppColors.dark : AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: ativa ? AppColors.dark : AppColors.border,
            ),
          ),
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 240),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: ativa ? Colors.white : AppColors.textSecondary,
            ),
            child: Text(rotulo),
          ),
        ),
      ),
    );
  }
}

class _GraficoGanhos extends StatefulWidget {
  final List<BarraGanho> barras;

  const _GraficoGanhos({super.key, required this.barras});

  @override
  State<_GraficoGanhos> createState() => _GraficoGanhosState();
}

class _GraficoGanhosState extends State<_GraficoGanhos> {
  static const _alturaPlot = 120.0;

  /// Barra tocada pelo usuário; sem toque, destaca a de maior valor.
  int? _selecionada;

  @override
  void didUpdateWidget(_GraficoGanhos oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.barras.length != widget.barras.length) {
      _selecionada = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final barras = widget.barras;
    final maxValor = barras.fold<double>(
      0,
      (max, barra) => barra.valor > max ? barra.valor : max,
    );
    final topo = _tetoEscala(maxValor);
    final destaque = _selecionada ?? _indiceMaior(barras);
    final emFoco = destaque >= 0 && destaque < barras.length
        ? barras[destaque]
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 34,
          child: emFoco == null
              ? null
              : _DicaBarra(
                  barra: emFoco,
                  tocada: _selecionada != null,
                ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _EixoValores(topo: topo, altura: _alturaPlot),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                children: [
                  SizedBox(
                    height: _alturaPlot,
                    child: Stack(
                      children: [
                        const Positioned.fill(
                          child: _LinhasGrade(divisoes: 3),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (var i = 0; i < barras.length; i++)
                              Expanded(
                                child: _Barra(
                                  valor: barras[i].valor,
                                  topo: topo,
                                  altura: _alturaPlot,
                                  destaque: i == destaque,
                                  atraso: i * 22,
                                  espacamento: barras.length > 12 ? 1.5 : 3,
                                  onTap: () => setState(
                                    () => _selecionada =
                                        _selecionada == i ? null : i,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (var i = 0; i < barras.length; i++)
                        Expanded(
                          child: Text(
                            i == destaque || _rotuloVisivel(i, barras.length)
                                ? barras[i].rotulo
                                : '',
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: i == destaque
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                              color: i == destaque
                                  ? AppColors.textPrimary
                                  : AppColors.textTertiary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Com muitas barras, só alguns rótulos cabem sem sobrepor.
  bool _rotuloVisivel(int indice, int total) {
    if (total <= 12) return true;
    final passo = (total / 6).ceil();
    return indice % passo == 0 || indice == total - 1;
  }

  int _indiceMaior(List<BarraGanho> barras) {
    var indice = -1;
    var maior = 0.0;
    for (var i = 0; i < barras.length; i++) {
      if (barras[i].valor > maior) {
        maior = barras[i].valor;
        indice = i;
      }
    }
    return indice;
  }
}

class _DicaBarra extends StatelessWidget {
  final BarraGanho barra;
  final bool tocada;

  const _DicaBarra({required this.barra, required this.tocada});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: Container(
          key: ValueKey('${barra.descricao}-${barra.valor}'),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: tocada ? AppColors.dark : AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                barra.descricao,
                style: TextStyle(
                  fontSize: 11,
                  color: tocada ? Colors.white70 : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                AppFormatters.currency(barra.valor),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: tocada ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EixoValores extends StatelessWidget {
  final double topo;
  final double altura;

  const _EixoValores({required this.topo, required this.altura});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: altura,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Só topo, meio e zero: o teto da escala é sempre divisível por 2,
          // então os três rótulos saem redondos.
          for (final fracao in [1.0, 0.5, 0.0])
            Text(
              _abreviarValor(topo * fracao),
              style: const TextStyle(
                fontSize: 9,
                color: AppColors.textTertiary,
              ),
            ),
        ],
      ),
    );
  }
}

class _LinhasGrade extends StatelessWidget {
  final int divisoes;

  const _LinhasGrade({required this.divisoes});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(
        divisoes,
        (_) => Container(height: 1, color: AppColors.border),
      ),
    );
  }
}

class _Barra extends StatelessWidget {
  final double valor;
  final double topo;
  final double altura;
  final bool destaque;
  final int atraso;
  final double espacamento;
  final VoidCallback onTap;

  const _Barra({
    required this.valor,
    required this.topo,
    required this.altura,
    required this.destaque,
    required this.atraso,
    required this.espacamento,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final alvo = topo == 0
        ? 4.0
        : (altura * (valor / topo)).clamp(4.0, altura);

    return GestureDetector(
      onTap: onTap,
      // Toda a coluna responde ao toque, não só a parte pintada da barra.
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: espacamento),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: alvo),
            duration: Duration(milliseconds: 420 + atraso),
            curve: Curves.easeOutCubic,
            builder: (context, valorAnimado, _) => AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: double.infinity,
              height: valorAnimado,
              decoration: BoxDecoration(
                color: destaque ? AppColors.primary : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingChart extends StatelessWidget {
  const _LoadingChart();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 180,
      child: Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
          strokeWidth: 2,
        ),
      ),
    );
  }
}

/// Arredonda o topo da escala para um valor redondo acima do maior ganho,
/// usando passos 1 / 2 / 5 na magnitude certa. Funciona de centavos a milhões.
double _tetoEscala(double maxValor) {
  if (maxValor <= 0) return 100;

  var magnitude = 10.0;
  while (magnitude * 10 <= maxValor) {
    magnitude *= 10;
  }

  for (final passo in [1.0, 2.0, 5.0, 10.0]) {
    final candidato = magnitude * passo;
    if (maxValor <= candidato) return candidato;
  }
  return magnitude * 10;
}

String _abreviarValor(double valor) {
  if (valor >= 1000000) {
    return 'R\$ ${_semZeroSobrando(valor / 1000000)}mi';
  }
  if (valor >= 1000) {
    return 'R\$ ${_semZeroSobrando(valor / 1000)}k';
  }
  return 'R\$ ${valor.toStringAsFixed(0)}';
}

String _semZeroSobrando(double valor) =>
    valor % 1 == 0 ? valor.toStringAsFixed(0) : valor.toStringAsFixed(1);