import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/navegacao.dart';
import '../models/wallet_model.dart';
import '../services/wallet_service.dart';

export '../services/wallet_service.dart' show walletProvider;

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  bool _saldoOculto = false;

  void _recarregar() {
    ref.invalidate(walletProvider);
    ref.invalidate(movementsProvider);
    ref.invalidate(withdrawalsProvider);
    ref.invalidate(pixKeyProvider);
  }

  Future<void> _sacar() async {
    final PixKeyModel? chave;
    try {
      chave = await ref.read(pixKeyProvider.future);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível abrir o saque. Tente de novo.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    if (!mounted) return;
    if (chave == null) {
      // Sem chave não há para onde sacar: cadastra primeiro e segue para o saque.
      final salvou = await context.push<bool>('/wallet/pix-key');
      if (salvou != true || !mounted) return;
    }
    await context.push('/wallet/withdraw');
    if (mounted) _recarregar();
  }

  @override
  Widget build(BuildContext context) {
    final carteira = ref.watch(walletProvider);
    final movimentos = ref.watch(movementsProvider);
    final saques = ref.watch(withdrawalsProvider).valueOrNull ?? const [];
    final chave = ref.watch(pixKeyProvider).valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async => _recarregar(),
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
                  tooltip: _saldoOculto ? 'Mostrar saldo' : 'Esconder saldo',
                  icon: Icon(
                    _saldoOculto
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: Colors.white,
                  ),
                  onPressed: () => setState(() => _saldoOculto = !_saldoOculto),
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
                    error: (_, _) => const Center(
                      child: Text(
                        'Não foi possível carregar o saldo.',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                    data: (wallet) =>
                        _Saldo(wallet: wallet, oculto: _saldoOculto),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _sacar,
                        icon: const Icon(Icons.arrow_upward_rounded, size: 20),
                        label: const Text(
                          'Sacar',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ChavePixAtalho(chave: chave),
                  ],
                ),
              ),
            ),
            if (saques.isNotEmpty)
              SliverToBoxAdapter(child: _Saques(saques: saques)),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 20, 16, 4),
                child: Text(
                  'Extrato',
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
              error: (_, _) => const SliverToBoxAdapter(
                child: _Vazio(texto: 'Não foi possível carregar o extrato.'),
              ),
              data: (lista) => lista.isEmpty
                  ? const SliverToBoxAdapter(
                      child: _Vazio(
                        texto:
                            'Quando um pagamento for liberado, ele aparece aqui.',
                      ),
                    )
                  : SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (_, i) => _MovimentoTile(movimento: lista[i]),
                        childCount: lista.length,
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

class _Saldo extends StatelessWidget {
  final WalletModel wallet;
  final bool oculto;

  const _Saldo({required this.wallet, required this.oculto});

  @override
  Widget build(BuildContext context) {
    return Padding(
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
          Text(
            oculto ? 'R\$ ••••••' : AppFormatters.currency(wallet.saldo),
            style: const TextStyle(
              fontSize: 36,
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 12,
                color: AppColors.primaryLight,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  oculto
                      ? 'Valores retidos em OS ativas'
                      : '+ ${AppFormatters.currency(wallet.saldoBloqueado)} retidos em OS ativas',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.primaryLight,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChavePixAtalho extends StatelessWidget {
  final PixKeyModel? chave;

  const _ChavePixAtalho({required this.chave});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.push('/wallet/pix-key'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(Icons.pix_rounded, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Chave Pix para receber',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      chave?.chaveMascarada ?? 'Nenhuma cadastrada',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Saques extends StatelessWidget {
  final List<WithdrawalModel> saques;

  const _Saques({required this.saques});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Saques',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          for (final saque in saques)
            InkWell(
              onTap: () => context.push(
                '/wallet/withdrawals/${Uri.encodeComponent(saque.id)}',
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            saque.statusLabel,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: saque.emAndamento
                                  ? AppColors.primary
                                  : AppColors.textPrimary,
                            ),
                          ),
                          if (saque.solicitadoEm != null)
                            Text(
                              AppFormatters.dateTime(saque.solicitadoEm!),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      AppFormatters.currency(saque.valor),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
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
        '${credito ? '+' : '−'} ${AppFormatters.currency(movimento.valor.abs())}',
        style: TextStyle(
          fontSize: 14,
          fontWeight: credito ? FontWeight.w700 : FontWeight.w500,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _Vazio extends StatelessWidget {
  final String texto;

  const _Vazio({required this.texto});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Text(
        texto,
        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
      ),
    );
  }
}
