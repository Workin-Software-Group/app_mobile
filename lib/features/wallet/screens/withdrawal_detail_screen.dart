import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../models/wallet_model.dart';
import '../services/wallet_service.dart';

class WithdrawalDetailScreen extends ConsumerWidget {
  final String withdrawalId;

  const WithdrawalDetailScreen({super.key, required this.withdrawalId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saqueAsync = ref.watch(withdrawalProvider(withdrawalId));
    final prazo = ref.watch(walletProvider).valueOrNull?.saquePrazoDiasUteis;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Saque',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: saqueAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (_, _) =>
            const Center(child: Text('Não foi possível carregar o saque.')),
        data: (saque) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async =>
              ref.invalidate(withdrawalProvider(withdrawalId)),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: Column(
                  children: [
                    const Text(
                      'Valor do saque',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppFormatters.currency(saque.valor),
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (saque.destino != null)
                      Text(
                        'Pix · ${saque.destino}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (saque.falhou)
                _Falha(saque: saque)
              else
                _Etapas(saque: saque, prazo: prazo),
            ],
          ),
        ),
      ),
    );
  }
}

class _Etapas extends StatelessWidget {
  final WithdrawalModel saque;
  final int? prazo;

  const _Etapas({required this.saque, required this.prazo});

  @override
  Widget build(BuildContext context) {
    final etapa = switch (saque.status) {
      'SOLICITADO' => 0,
      'EM_PROCESSAMENTO' => 1,
      _ => 2,
    };
    final previsao = prazo == null ? '' : ' em até $prazo dias úteis';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              _Etapa(
                titulo: 'Solicitado',
                texto: saque.solicitadoEm == null
                    ? null
                    : AppFormatters.dateTime(saque.solicitadoEm!),
                indice: 0,
                atual: etapa,
              ),
              _Etapa(
                titulo: 'Em processamento',
                texto: 'A Workin faz a transferência$previsao',
                indice: 1,
                atual: etapa,
              ),
              _Etapa(
                titulo: 'Concluído',
                texto: saque.concluido && saque.processadoEm != null
                    ? AppFormatters.dateTime(saque.processadoEm!)
                    : 'Avisamos você por notificação',
                indice: 2,
                atual: etapa,
                ultimo: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (saque.emAndamento)
          const Text(
            'Se a transferência falhar, o valor volta para a sua carteira.',
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
      ],
    );
  }
}

class _Etapa extends StatelessWidget {
  final String titulo;
  final String? texto;
  final int indice;
  final int atual;
  final bool ultimo;

  const _Etapa({
    required this.titulo,
    required this.texto,
    required this.indice,
    required this.atual,
    this.ultimo = false,
  });

  @override
  Widget build(BuildContext context) {
    final feito = indice < atual || (ultimo && indice == atual);
    final emCurso = indice == atual && !feito;
    return Padding(
      padding: EdgeInsets.only(bottom: ultimo ? 0 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: feito
                  ? AppColors.dark
                  : emCurso
                  ? AppColors.primary
                  : Colors.transparent,
              border: feito || emCurso
                  ? null
                  : Border.all(color: AppColors.border, width: 1.5),
            ),
            child: feito
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: feito || emCurso
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: emCurso
                        ? AppColors.primary
                        : feito
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
                if (texto != null)
                  Text(
                    texto!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Falha extends StatelessWidget {
  final WithdrawalModel saque;

  const _Falha({required this.saque});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Saque não concluído',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            [
              if (saque.motivoFalha != null) saque.motivoFalha!,
              'O valor voltou para a sua carteira.',
            ].join('\n'),
            style: const TextStyle(fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }
}
