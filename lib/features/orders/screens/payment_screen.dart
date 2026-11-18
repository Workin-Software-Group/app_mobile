import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/kyc_guard.dart';
import '../../../core/utils/navegacao.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/workin_icon.dart';
import '../../home/providers/home_provider.dart';
import '../models/order_model.dart';
import '../models/pix_payment_model.dart';
import '../providers/order_detail_provider.dart';
import '../services/pix_payment_service.dart';
import 'orders_list_screen.dart';

/// Pagamento da OS via Pix. O status exibido vem sempre do servidor: a tela só
/// considera pago quando a API confirma (webhook do Mercado Pago ou consulta).
class PaymentScreen extends ConsumerStatefulWidget {
  final String orderId;

  const PaymentScreen({super.key, required this.orderId});

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen>
    with WidgetsBindingObserver {
  static const _intervaloConsulta = Duration(seconds: 5);

  PixPaymentModel? _pix;
  Uint8List? _qrImagem;
  String? _erro;
  bool _gerando = false;
  bool _simulando = false;
  bool _concluido = false;
  DateTime _agora = DateTime.now();
  Timer? _relogio;
  Timer? _consulta;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _gerarPix();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _relogio?.cancel();
    _consulta?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // O cliente costuma sair para o app do banco e voltar: confere na hora.
    if (state == AppLifecycleState.resumed) _consultar();
  }

  Future<void> _gerarPix() async {
    if (_gerando) return;
    setState(() {
      _gerando = true;
      _erro = null;
    });
    try {
      final pix = await criarPix(widget.orderId);
      if (!mounted) return;
      _aplicar(pix);
      if (pix.isPendente) _iniciarTimers();
    } on ApiException catch (e) {
      if (!mounted) return;
      // A OS já foi paga (por exemplo, numa tentativa anterior): segue para o sucesso.
      if (e.code == 'INVALID_STATUS') {
        await _verificarOsPaga();
      } else {
        setState(() => _erro = e.message);
        if (isKycRequiredError(e)) await showKycRequiredDialog(context);
      }
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não foi possível gerar o Pix.');
    } finally {
      if (mounted) setState(() => _gerando = false);
    }
  }

  void _iniciarTimers() {
    _relogio?.cancel();
    _consulta?.cancel();
    _relogio = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _agora = DateTime.now());
    });
    _consulta = Timer.periodic(_intervaloConsulta, (_) => _consultar());
  }

  Future<void> _consultar() async {
    final pix = _pix;
    if (pix == null || !pix.isPendente || _concluido) return;
    try {
      final atual = await buscarPix(pix.id);
      if (mounted) _aplicar(atual);
    } catch (_) {
      // Falha de rede momentânea: a próxima consulta tenta de novo.
    }
  }

  void _aplicar(PixPaymentModel pix) {
    if (pix.isAprovado) {
      _concluir();
      return;
    }
    var imagem = _qrImagem;
    if (pix.qrCodeBase64 == null) {
      imagem = null;
    } else if (pix.qrCodeBase64 != _pix?.qrCodeBase64) {
      try {
        imagem = base64Decode(pix.qrCodeBase64!);
      } on FormatException {
        imagem = null;
      }
    }
    setState(() {
      _pix = pix;
      _qrImagem = imagem;
      _agora = DateTime.now();
    });
    if (!pix.isPendente) {
      _consulta?.cancel();
      _relogio?.cancel();
    }
  }

  Future<void> _verificarOsPaga() async {
    ref.invalidate(orderDetailProvider(widget.orderId));
    var mensagem = 'Esta ordem não aguarda pagamento.';
    try {
      final order = await ref.read(orderDetailProvider(widget.orderId).future);
      if (!mounted) return;
      if (order.status == 'AGUARDANDO_AGENDAMENTO') {
        mensagem =
            'O prestador ainda não marcou a data. Você paga depois que o '
            'serviço for agendado.';
      } else if (order.status != 'AGUARDANDO_PAGAMENTO' &&
          order.status != 'CANCELADO') {
        _concluir();
        return;
      }
    } catch (_) {
      // Cai na mensagem genérica.
    }
    if (mounted) setState(() => _erro = mensagem);
  }

  void _concluir() {
    if (_concluido) return;
    _concluido = true;
    _consulta?.cancel();
    _relogio?.cancel();
    ref.invalidate(orderDetailProvider(widget.orderId));
    ref.invalidate(ordersProvider);
    ref.invalidate(homeOrdersProvider);
    final orderId = Uri.encodeQueryComponent(widget.orderId);
    context.pushReplacement('/payment-success?orderId=$orderId');
  }

  Future<void> _copiarCodigo() async {
    final codigo = _pix?.qrCode;
    if (codigo == null) return;
    await Clipboard.setData(ClipboardData(text: codigo));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Código Pix copiado. Cole no app do seu banco.'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _simular() async {
    final pix = _pix;
    if (pix == null || _simulando) return;
    setState(() => _simulando = true);
    try {
      final atual = await simularAprovacaoPix(pix.id);
      if (mounted) _aplicar(atual);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _simulando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = ref.watch(orderDetailProvider(widget.orderId)).valueOrNull;
    final pix = _pix;
    final expirado = pix != null && (pix.isEncerrado || pix.expirouEm(_agora));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(
          onPressed: () => voltar(
            context,
            fallback: '/client/orders/${Uri.encodeComponent(widget.orderId)}',
          ),
        ),
        title: Column(
          children: [
            const Text(
              'Pagamento via Pix',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            if (order != null && order.codigoOs.isNotEmpty)
              Text(
                order.codigoOs,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (pix != null) ...[
              _ResumoCard(order: order, pix: pix),
              const SizedBox(height: 20),
            ],
            if (_erro != null)
              _ErroPix(mensagem: _erro!, onTentar: _gerarPix)
            else if (pix == null)
              const _GerandoPix()
            else if (expirado)
              _PixExpirado(gerando: _gerando, onGerar: _gerarPix)
            else ...[
              _QrCodeCard(
                imagem: _qrImagem,
                restante: pix.tempoRestante(_agora),
                onCopiar: pix.qrCode == null ? null : _copiarCodigo,
              ),
              const SizedBox(height: 16),
              const _InstrucoesPix(),
              if (pix.simulado) ...[
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: _simulando ? null : _simular,
                  child: Text(
                    _simulando
                        ? 'Simulando...'
                        : 'Simular pagamento (ambiente de testes)',
                  ),
                ),
              ],
            ],
            const SizedBox(height: 20),
            const _ProtecaoBanner(),
          ],
        ),
      ),
    );
  }
}

// ── Resumo da OS (dark) ───────────────────────────────────────────────────
class _ResumoCard extends StatelessWidget {
  final OrderModel? order;
  final PixPaymentModel pix;

  const _ResumoCard({required this.order, required this.pix});

  @override
  Widget build(BuildContext context) {
    final prestador = order?.prestadorNome;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.dark,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          if (prestador != null) ...[
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  AppAvatar(
                    name: prestador,
                    imageUrl: order?.prestadorFoto,
                    radius: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'PRESTADOR',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.white38,
                            letterSpacing: 0.8,
                          ),
                        ),
                        Text(
                          prestador,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(height: 1, color: Colors.white.withValues(alpha: 0.08)),
          ],
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                if (order?.dataAgendada != null) ...[
                  _ValueRow(
                    label: 'Agendado para',
                    value: AppFormatters.dateTimeCompact(order!.dataAgendada!),
                    small: true,
                  ),
                  const SizedBox(height: 8),
                ],
                _ValueRow(
                  label: order?.servicoTitulo ?? 'Serviço',
                  value: AppFormatters.currency(pix.valorServico),
                ),
                const SizedBox(height: 8),
                _ValueRow(
                  label:
                      'Taxa Workin (${formatarPercentual(pix.taxaClientePercentual)})',
                  value: AppFormatters.currency(pix.taxaCliente),
                  small: true,
                ),
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
                _ValueRow(
                  label: 'TOTAL',
                  value: AppFormatters.currency(pix.valorTotal),
                  large: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ValueRow extends StatelessWidget {
  final String label, value;
  final bool small, large;

  const _ValueRow({
    required this.label,
    required this.value,
    this.small = false,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: small ? 12 : 14,
              color: small ? Colors.white60 : Colors.white,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: large ? 22 : (small ? 13 : 15),
            fontWeight: large ? FontWeight.w800 : FontWeight.w500,
            color: large ? AppColors.primaryLight : Colors.white,
          ),
        ),
      ],
    );
  }
}

// ── QR Code + copia e cola ────────────────────────────────────────────────
class _QrCodeCard extends StatelessWidget {
  final Uint8List? imagem;
  final Duration restante;
  final VoidCallback? onCopiar;

  const _QrCodeCard({
    required this.imagem,
    required this.restante,
    required this.onCopiar,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  'Aguardando pagamento · ${formatarContagem(restante)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (imagem != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                imagem!,
                width: 220,
                height: 220,
                fit: BoxFit.contain,
                gaplessPlayback: true,
              ),
            )
          else
            Container(
              width: 220,
              height: 120,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Use o código copia e cola abaixo',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onCopiar,
              icon: const WorkinIcon(WorkinIcons.codigo, size: 18),
              label: const Text(
                'Copiar código Pix',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InstrucoesPix extends StatelessWidget {
  const _InstrucoesPix();

  static const _passos = [
    'Copie o código ou escaneie o QR Code.',
    'No app do seu banco, escolha pagar com Pix copia e cola.',
    'Confirme o pagamento. Esta tela atualiza sozinha.',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < _passos.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.dark,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _passos[i],
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ── Estados: gerando, expirado, erro ──────────────────────────────────────
class _GerandoPix extends StatelessWidget {
  const _GerandoPix();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          CircularProgressIndicator(color: AppColors.primary),
          SizedBox(height: 16),
          Text(
            'Gerando o seu Pix...',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _PixExpirado extends StatelessWidget {
  final bool gerando;
  final VoidCallback onGerar;

  const _PixExpirado({required this.gerando, required this.onGerar});

  @override
  Widget build(BuildContext context) {
    return _AvisoCard(
      icone: WorkinIcons.relogio,
      cor: AppColors.warning,
      fundo: AppColors.warningLight,
      titulo: 'Este Pix expirou',
      texto:
          'O código não pode mais ser pago. Gere um novo para concluir o pagamento.',
      botao: gerando ? 'Gerando...' : 'Gerar novo Pix',
      onBotao: gerando ? null : onGerar,
    );
  }
}

class _ErroPix extends StatelessWidget {
  final String mensagem;
  final VoidCallback onTentar;

  const _ErroPix({required this.mensagem, required this.onTentar});

  @override
  Widget build(BuildContext context) {
    return _AvisoCard(
      icone: WorkinIcons.erro,
      cor: AppColors.error,
      fundo: AppColors.errorLight,
      titulo: 'Não foi possível gerar o Pix',
      texto: mensagem,
      botao: 'Tentar novamente',
      onBotao: onTentar,
    );
  }
}

class _AvisoCard extends StatelessWidget {
  final WorkinIcons icone;
  final Color cor, fundo;
  final String titulo, texto, botao;
  final VoidCallback? onBotao;

  const _AvisoCard({
    required this.icone,
    required this.cor,
    required this.fundo,
    required this.titulo,
    required this.texto,
    required this.botao,
    required this.onBotao,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          WorkinIcon(icone, color: cor, size: 32),
          const SizedBox(height: 12),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            texto,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onBotao,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(botao),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProtecaoBanner extends StatelessWidget {
  const _ProtecaoBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.infoLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const WorkinIcon(
            WorkinIcons.cadeado,
            color: AppColors.info,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: const TextSpan(
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
                children: [
                  TextSpan(
                    text: 'Pagamento protegido pela Workin\n',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  TextSpan(
                    text:
                        'Seu dinheiro fica retido com a gente. Liberamos para o prestador só depois que você aprovar o serviço.',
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
