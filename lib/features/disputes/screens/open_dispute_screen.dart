import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/voice_input_button.dart';
import '../services/dispute_response_parser.dart';

class OpenDisputeScreen extends ConsumerStatefulWidget {
  final String ordemServicoId;
  final String codigoOs;
  final String valorOs;
  final String prestadorNome;
  final String? prestadorFoto;

  const OpenDisputeScreen({
    super.key,
    required this.ordemServicoId,
    required this.codigoOs,
    this.valorOs = '0',
    this.prestadorNome = 'Prestador',
    this.prestadorFoto,
  });

  @override
  ConsumerState<OpenDisputeScreen> createState() => _OpenDisputeScreenState();
}

class _OpenDisputeScreenState extends ConsumerState<OpenDisputeScreen> {
  final _motivoCtrl = TextEditingController();
  String? _tipoSelecionado;
  bool _isLoading = false;
  int _charCount = 0;

  static const _tipos = [
    (
      'nao_concluido',
      'Serviço não concluído',
      Icons.cancel_outlined,
      'O prestador não finalizou o que foi combinado',
    ),
    (
      'qualidade',
      'Qualidade insatisfatória',
      Icons.thumb_down_outlined,
      'O serviço foi feito mas com baixa qualidade',
    ),
    (
      'nao_apareceu',
      'Prestador não apareceu',
      Icons.person_off_outlined,
      'O prestador não compareceu no horário agendado',
    ),
    (
      'cobranca',
      'Cobrança indevida',
      Icons.attach_money_rounded,
      'Fui cobrado por algo não acordado',
    ),
    (
      'outro',
      'Outro motivo',
      Icons.help_outline_rounded,
      'Descreva o motivo abaixo',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _motivoCtrl.addListener(
      () => setState(() => _charCount = _motivoCtrl.text.length),
    );
  }

  @override
  void dispose() {
    _motivoCtrl.dispose();
    super.dispose();
  }

  Future<void> _abrir() async {
    if (_tipoSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione o motivo da disputa')),
      );
      return;
    }
    if (_motivoCtrl.text.trim().length < 50) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Descreva com pelo menos 50 caracteres')),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final res = await ApiClient.dio.post(
        '/disputes',
        data: {
          'ordem_servico_id': widget.ordemServicoId,
          'motivo': _motivoCtrl.text.trim(),
        },
      );
      final disputa = parseDisputeMap(res.data);
      final id = disputa['id']?.toString().trim();
      if (id == null || id.isEmpty) {
        throw const FormatException('Disputa criada sem identificador.');
      }
      if (!mounted) return;
      context.pushReplacement('/disputes/$id');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nao foi possivel abrir a disputa. Tente novamente.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text(
          'Abrir disputa',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── OS info ────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        AppAvatar(
                          name: widget.prestadorNome,
                          imageUrl: widget.prestadorFoto,
                          radius: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.prestadorNome,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                widget.codigoOs,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          'R\$ ${widget.valorOs}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Info box ───────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.infoLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.info.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.info,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Ao abrir uma disputa, o pagamento fica retido até a resolução. Nossa equipe analisará as evidências e responderá em até 24h.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Motivo ─────────────────────────────────
                  const Text(
                    'O que aconteceu?',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  ..._tipos.map((tipo) {
                    final sel = _tipoSelecionado == tipo.$1;
                    return GestureDetector(
                      onTap: () {
                        setState(() => _tipoSelecionado = tipo.$1);
                        if (tipo.$1 != 'outro' && _motivoCtrl.text.isEmpty) {
                          _motivoCtrl.text = tipo.$4;
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: sel ? AppColors.errorLight : AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: sel ? AppColors.error : AppColors.border,
                            width: sel ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: sel
                                    ? AppColors.error.withValues(alpha: 0.15)
                                    : AppColors.background,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                tipo.$3,
                                size: 20,
                                color: sel
                                    ? AppColors.error
                                    : AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tipo.$2,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: sel
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    tipo.$4,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: sel
                                    ? AppColors.error
                                    : Colors.transparent,
                                border: Border.all(
                                  color: sel
                                      ? AppColors.error
                                      : AppColors.border,
                                  width: 2,
                                ),
                              ),
                              child: sel
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 12,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 16),
                  // ── Descrição ──────────────────────────────
                  Row(
                    children: [
                      const Text(
                        'Descrição detalhada',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$_charCount/500',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  VoiceInputCorner(
                    controller: _motivoCtrl,
                    maxLength: 500,
                    child: TextField(
                      controller: _motivoCtrl,
                      maxLines: 5,
                      maxLength: 500,
                      decoration: InputDecoration(
                        hintText:
                            'Descreva com detalhes o que aconteceu (mínimo 50 caracteres)...',
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textTertiary,
                          height: 1.5,
                        ),
                        filled: true,
                        fillColor: AppColors.background,
                        counterText: '',
                        contentPadding: const EdgeInsets.fromLTRB(
                          14,
                          14,
                          48,
                          14,
                        ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.error,
                          width: 2,
                        ),
                      ),
                    ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_charCount < 50 && _charCount > 0)
                    Text(
                      '${50 - _charCount} caracteres a mais',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.error,
                      ),
                    ),
                ],
              ),
            ),
          ),

          // ── Botão ──────────────────────────────────────────
          Container(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              MediaQuery.of(context).padding.bottom + 14,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _abrir,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.gavel_rounded, size: 18),
                          SizedBox(width: 8),
                          Text(
                            'Abrir disputa',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
