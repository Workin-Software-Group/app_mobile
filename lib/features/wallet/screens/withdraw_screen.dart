import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/kyc_guard.dart';
import '../../../core/widgets/app_button.dart';
import '../models/wallet_model.dart';
import '../services/wallet_service.dart';

class WithdrawScreen extends ConsumerStatefulWidget {
  const WithdrawScreen({super.key});

  @override
  ConsumerState<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends ConsumerState<WithdrawScreen> {
  final _valor = TextEditingController(text: _textoCentavos(0));
  int _centavos = 0;
  bool _enviando = false;

  @override
  void dispose() {
    _valor.dispose();
    super.dispose();
  }

  static String _textoCentavos(int centavos) =>
      AppFormatters.currency(centavos / 100);

  void _definirCentavos(int centavos) {
    setState(() => _centavos = centavos);
    final texto = _textoCentavos(centavos);
    _valor.value = TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: texto.length),
    );
  }

  String? _problema(WalletModel carteira) {
    if (_centavos == 0) return null;
    if (_centavos < (carteira.saqueMinimo * 100).round()) {
      return 'O valor mínimo é ${AppFormatters.currency(carteira.saqueMinimo)}.';
    }
    if (_centavos > (carteira.saldo * 100).round()) {
      return 'Valor maior que o saldo disponível.';
    }
    return null;
  }

  Future<void> _confirmar(PixKeyModel chave) async {
    if (_enviando) return;
    setState(() => _enviando = true);
    try {
      final saque = await solicitarSaque(
        centavos: _centavos,
        contaId: chave.id,
      );
      ref.invalidate(walletProvider);
      ref.invalidate(movementsProvider);
      ref.invalidate(withdrawalsProvider);
      if (!mounted) return;
      context.pushReplacement(
        '/wallet/withdrawals/${Uri.encodeComponent(saque.id)}',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      if (isKycRequiredError(e)) {
        await showKycRequiredDialog(context);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final carteira = ref.watch(walletProvider).valueOrNull;
    final chave = ref.watch(pixKeyProvider).valueOrNull;
    final carregando = carteira == null;
    final problema = carregando ? null : _problema(carteira);
    final emCarencia = chave?.emCarencia(DateTime.now()) ?? false;
    final podeConfirmar =
        !carregando &&
        chave != null &&
        !emCarencia &&
        _centavos > 0 &&
        problema == null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Sacar',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: carregando
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Quanto você quer sacar?',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            TextField(
                              key: const ValueKey('valor-saque'),
                              controller: _valor,
                              autofocus: true,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(10),
                              ],
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                              ),
                              decoration: const InputDecoration(
                                border: UnderlineInputBorder(),
                                enabledBorder: UnderlineInputBorder(
                                  borderSide: BorderSide(
                                    color: AppColors.primary,
                                    width: 2,
                                  ),
                                ),
                                focusedBorder: UnderlineInputBorder(
                                  borderSide: BorderSide(
                                    color: AppColors.primary,
                                    width: 2,
                                  ),
                                ),
                                filled: false,
                              ),
                              onChanged: (texto) => _definirCentavos(
                                int.tryParse(
                                      texto.replaceAll(RegExp(r'\D'), ''),
                                    ) ??
                                    0,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Disponível: ${AppFormatters.currency(carteira.saldo)}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => _definirCentavos(
                                    (carteira.saldo * 100).round(),
                                  ),
                                  child: const Text(
                                    'Sacar tudo',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (problema != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                problema,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                            const SizedBox(height: 24),
                            const Text(
                              'Vai para',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            if (chave != null) _ChaveCard(chave: chave),
                            const SizedBox(height: 16),
                            if (emCarencia)
                              _Aviso(
                                cor: AppColors.warningLight,
                                texto:
                                    'Sua chave Pix foi alterada há pouco. Por segurança, o saque libera em '
                                    '${AppFormatters.dateTime(chave!.liberadaEm!)}.',
                              )
                            else
                              _Aviso(
                                cor: AppColors.infoLight,
                                texto:
                                    'Mínimo de ${AppFormatters.currency(carteira.saqueMinimo)}. '
                                    'O valor sai do seu saldo agora e a Workin faz a transferência '
                                    'em até ${carteira.saquePrazoDiasUteis} dias úteis.',
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    AppButton(
                      label: _centavos == 0
                          ? 'Confirmar saque'
                          : 'Confirmar saque de ${_textoCentavos(_centavos)}',
                      isLoading: _enviando,
                      onPressed: podeConfirmar ? () => _confirmar(chave) : null,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _ChaveCard extends StatelessWidget {
  final PixKeyModel chave;

  const _ChaveCard({required this.chave});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.pix_rounded, size: 20, color: AppColors.textPrimary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pix · ${chave.tipoLabel}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  chave.chaveMascarada,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => context.push('/wallet/pix-key'),
            child: const Text(
              'Trocar',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  final Color cor;
  final String texto;

  const _Aviso({required this.cor, required this.texto});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 13,
          height: 1.4,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}
