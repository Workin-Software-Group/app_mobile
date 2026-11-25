import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../models/wallet_model.dart';
import '../wallet_providers.dart';
import '../widgets/earnings_chart_card.dart';
import '../widgets/pix_key_card.dart';
import '../widgets/withdraw_sheet.dart';

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  bool _ocultarSaldo = false;

  Future<void> _atualizar() async {
    ref.invalidate(walletProvider);
    ref.invalidate(transactionsProvider);
    ref.invalidate(bankAccountsProvider);
    await Future.wait([
      ref.read(walletProvider.future),
      ref.read(transactionsProvider.future),
      ref.read(bankAccountsProvider.future),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final walletAsync = ref.watch(walletProvider);
    final txAsync = ref.watch(transactionsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _atualizar,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 200,
              backgroundColor: AppColors.dark,
              leading: BackButton(
                onPressed: () => voltar(context, fallback: '/provider'),
                color: Colors.white,
              ),
              title: const Text(
                'Carteira',
                style: TextStyle(color: Colors.white),
              ),
              actions: [
                IconButton(
                  tooltip: 'Sacar via Pix',
                  icon: const _IconeSacarPix(),
                  onPressed: () => abrirSaquePix(context, ref),
                ),
                IconButton(
                  tooltip: _ocultarSaldo ? 'Mostrar saldo' : 'Ocultar saldo',
                  icon: Icon(
                    _ocultarSaldo
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: Colors.white,
                  ),
                  onPressed: () => setState(() => _ocultarSaldo = !_ocultarSaldo),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  color: AppColors.dark,
                  child: carteira.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                    error: (_, __) => const SizedBox(),
                    data: (wallet) => Padding(
                      padding: const EdgeInsets.fromLTRB(24, 80, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          const Text(
                            'SALDO DISPONÍVEL',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white60,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          _SaldoHero(
                            wallet: wallet,
                            ocultar: _ocultarSaldo,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.lock_outline_rounded,
                                size: 12,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _ocultarSaldo
                                    ? '+ •••••• retidos em OS ativas'
                                    : '+ ${AppFormatters.currency(wallet.saldoBloqueado)} retidos em OS ativas',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    data: (wallet) =>
                        _Saldo(wallet: wallet, oculto: _saldoOculto),
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            const SliverToBoxAdapter(child: PixKeyCard()),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: EarningsChartCard(),
              ),
            ),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'Movimentações',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            movimentos.when(
              loading: () => const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),
              ),
              error: (_, __) => SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Text(
                        'Não foi possível carregar o extrato.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      TextButton(
                        onPressed: () => ref.invalidate(transactionsProvider),
                        child: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (txs) => txs.isEmpty
                  ? const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
                        child: Text(
                          'Ainda não há movimentações na sua carteira.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  : SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (_, i) => _TransactionTile(tx: txs[i]),
                        childCount: txs.length,
                      ),
                    ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }
}

class _SaldoHero extends StatelessWidget {
  final WalletModel wallet;
  final bool ocultar;

  const _SaldoHero({required this.wallet, required this.ocultar});

  @override
  Widget build(BuildContext context) {
    if (ocultar) {
      return const Text(
        'R\$ •••••',
        style: TextStyle(
          fontSize: 44,
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
      );
    }

    final partes = wallet.saldo.toStringAsFixed(2).split('.');
    return RichText(
      text: TextSpan(
        children: [
          const TextSpan(
            text: 'R\$ ',
            style: TextStyle(
              fontSize: 20,
              color: Colors.white70,
              fontWeight: FontWeight.w400,
            ),
          ),
          TextSpan(
            text: partes[0],
            style: const TextStyle(
              fontSize: 44,
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          TextSpan(
            text: ',${partes[1]}',
            style: const TextStyle(
              fontSize: 24,
              color: Colors.white,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

/// Losango do Pix, para deixar claro que o saque sai por Pix.
class _IconeSacarPix extends StatelessWidget {
  const _IconeSacarPix();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.pix, size: 18, color: Colors.white),
    );
  }
}

class _MovimentoTile extends StatelessWidget {
  final MovementModel movimento;

  const _MovimentoTile({required this.movimento});

  @override
  Widget build(BuildContext context) {
    final credito = movimento.isCredito;
    final partes = [
      if (movimento.descricao != null) movimento.descricao!,
      if (movimento.criadoEm != null)
        AppFormatters.dateTime(movimento.criadoEm!),
    ];
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          credito ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
          color: AppColors.textPrimary,
          size: 20,
        ),
      ),
      title: Text(
        movimento.titulo,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        partes.join(' · '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
      trailing: Text(
        '${isCredit ? '+' : '-'} ${AppFormatters.currency(tx.valorAbsoluto)}',
        style: TextStyle(
          fontSize: 14,
          fontWeight: credito ? FontWeight.w700 : FontWeight.w500,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}
