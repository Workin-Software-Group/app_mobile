import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/kyc_guard.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/bank_account_model.dart';
import '../models/wallet_model.dart';
import '../wallet_providers.dart';

Future<void> abrirSaquePix(BuildContext context, WidgetRef ref) async {
  final user = ref.read(authProvider).user;
  if (user != null && !user.isVerificado) {
    await showKycRequiredDialog(context);
    return;
  }

  final wallet = await ref.read(walletProvider.future);
  final conta = await ref.read(pixAccountProvider.future);

  if (!context.mounted) return;

  if (conta == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Cadastre uma chave Pix antes de sacar. Ela será usada para o envio via Pix.',
        ),
      ),
    );
    return;
  }

  final solicitado = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _WithdrawSheet(wallet: wallet, conta: conta),
  );

  if (solicitado == true) {
    ref.invalidate(walletProvider);
    ref.invalidate(transactionsProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Saque solicitado. O valor será enviado para sua chave Pix cadastrada.',
          ),
        ),
      );
    }
  }
}

class _WithdrawSheet extends StatefulWidget {
  final WalletModel wallet;
  final BankAccountModel conta;

  const _WithdrawSheet({required this.wallet, required this.conta});

  @override
  State<_WithdrawSheet> createState() => _WithdrawSheetState();
}

class _WithdrawSheetState extends State<_WithdrawSheet> {
  final _valorCtrl = TextEditingController();
  String? _erro;
  bool _enviando = false;

  @override
  void dispose() {
    _valorCtrl.dispose();
    super.dispose();
  }

  double? _lerValor() {
    final texto = _valorCtrl.text.replaceAll(RegExp(r'[^\d,]'), '').replaceAll(',', '.');
    return double.tryParse(texto);
  }

  Future<void> _confirmar() async {
    final valor = _lerValor();
    if (valor == null || valor <= 0) {
      setState(() => _erro = 'Informe um valor válido.');
      return;
    }
    if (valor < widget.wallet.saqueMinimo) {
      setState(
        () => _erro =
            'Valor mínimo: ${AppFormatters.currency(widget.wallet.saqueMinimo)}',
      );
      return;
    }
    if (valor > widget.wallet.saldo) {
      setState(() => _erro = 'Saldo disponível insuficiente.');
      return;
    }
    if (!widget.conta.saqueLiberado) {
      setState(
        () => _erro =
            'Chave Pix em carência. Tente novamente depois de ${AppFormatters.dateTime(widget.conta.liberadaEm!)}.',
      );
      return;
    }

    setState(() {
      _enviando = true;
      _erro = null;
    });

    try {
      await ApiClient.dio.post(
        '/withdrawals',
        data: {
          'valor': valor.toStringAsFixed(2),
          'conta_bancaria_id': widget.conta.id,
        },
      );
      if (mounted) Navigator.of(context).pop(true);
    } on DioException catch (e) {
      final erro = ApiException.fromDio(e);
      if (isKycRequiredError(erro) && mounted) {
        Navigator.of(context).pop();
        await showKycRequiredDialog(context);
        return;
      }
      if (mounted) setState(() => _erro = erro.message);
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não foi possível solicitar o saque.');
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Sacar via Pix',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Disponível: ${AppFormatters.currency(widget.wallet.saldo)}',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.pix_rounded, size: 18, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Destino: ${widget.conta.exibicaoChave}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _valorCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d,]'))],
              decoration: InputDecoration(
                labelText: 'Valor do saque',
                hintText: '0,00',
                prefixText: 'R\$ ',
                filled: true,
                fillColor: AppColors.surfaceVariant,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Mínimo ${AppFormatters.currency(widget.wallet.saqueMinimo)} · '
              'prazo até ${widget.wallet.saquePrazoDiasUteis} dias úteis',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            if (_erro != null) ...[
              const SizedBox(height: 10),
              Text(_erro!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _enviando ? null : () => context.pop(),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: _enviando ? null : _confirmar,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    child: _enviando
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Sacar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}