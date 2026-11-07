import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/voice_input_button.dart';
import '../../discovery/screens/provider_profile_screen.dart';
import '../../home/providers/home_provider.dart';
import 'sent_reviews_screen.dart';

class ReviewScreen extends ConsumerStatefulWidget {
  final String ordemServicoId;
  final String prestadorNome;
  final String? prestadorFoto;
  final String titulo;
  final String codigoOs;

  const ReviewScreen({
    super.key,
    required this.ordemServicoId,
    required this.prestadorNome,
    this.prestadorFoto,
    required this.titulo,
    required this.codigoOs,
  });

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  int _nota = 5;
  final Set<String> _tags = {'Pontual', 'Caprichoso'};
  final _comentarioCtrl = TextEditingController();
  bool _isLoading = false;

  static const _allTags = [
    'Pontual',
    'Caprichoso',
    'Boa comunicação',
    'Resolveu rápido',
    'Preço justo',
    'Deixou limpo',
  ];

  static const _tagIcons = {
    'Pontual': Icons.schedule_rounded,
    'Caprichoso': Icons.bolt_rounded,
    'Boa comunicação': Icons.chat_bubble_outline_rounded,
    'Resolveu rápido': Icons.flash_on_rounded,
    'Preço justo': Icons.attach_money_rounded,
    'Deixou limpo': Icons.cleaning_services_rounded,
  };

  String get _notaLabel => switch (_nota) {
    5 => 'Excelente!',
    4 => 'Muito bom!',
    3 => 'Bom',
    2 => 'Regular',
    _ => 'Ruim',
  };

  Color get _notaColor => switch (_nota) {
    5 => AppColors.success,
    4 => AppColors.success,
    3 => AppColors.warning,
    2 => AppColors.warning,
    _ => AppColors.error,
  };

  Future<void> _send() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      await ApiClient.dio.post(
        '/reviews',
        data: {
          'ordem_servico_id': widget.ordemServicoId,
          'nota': _nota,
          if (_comentarioCtrl.text.trim().isNotEmpty)
            'comentario': _comentarioCtrl.text.trim(),
        },
      );
      if (mounted) {
        ref.invalidate(providerPublicProvider);
        ref.invalidate(providerReviewsProvider);
        ref.invalidate(homeProvidersProvider);
        ref.invalidate(providerHomeProvider);
        ref.invalidate(sentReviewsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Avaliação enviada! Obrigado.'),
            backgroundColor: AppColors.success,
          ),
        );
        context.go('/client');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nao foi possivel enviar a avaliacao.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _comentarioCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text(
          'Avaliar serviço',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        actions: [
          TextButton(
            onPressed: () => context.go('/client'),
            child: const Text(
              'Pular',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // ── Avatar do prestador ──────────────────
                  AppAvatar(
                    name: widget.prestadorNome,
                    imageUrl: widget.prestadorFoto,
                    radius: 44,
                  ),
                  const SizedBox(height: 14),

                  // ── Nome + info ───────────────────────────
                  Text(
                    widget.prestadorNome,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.codigoOs,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.titulo,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),

                  // ── Pergunta ──────────────────────────────
                  const Text(
                    'Como foi seu serviço?',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 14),

                  // ── Estrelas interativas ──────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (i) {
                      return GestureDetector(
                        key: ValueKey('nota-${i + 1}'),
                        onTap: () => setState(() => _nota = i + 1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            i < _nota
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 44,
                            color: i < _nota
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 8),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _notaColor,
                    ),
                    child: Text(_notaLabel),
                  ),
                  const SizedBox(height: 24),

                  // ── O que destacou ────────────────────────
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'O que destacou?',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _allTags.map((tag) {
                      final sel = _tags.contains(tag);
                      return GestureDetector(
                        onTap: () => setState(() {
                          if (sel) {
                            _tags.remove(tag);
                          } else {
                            _tags.add(tag);
                          }
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: sel ? AppColors.dark : AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: sel ? AppColors.dark : AppColors.border,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_tagIcons[tag] != null)
                                Icon(
                                  _tagIcons[tag]!,
                                  size: 13,
                                  color: sel
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                ),
                              if (_tagIcons[tag] != null)
                                const SizedBox(width: 5),
                              Text(
                                tag,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: sel
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                  color: sel
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  // ── Comentário ────────────────────────────
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Conte sua experiência (opcional)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  VoiceInputCorner(
                    controller: _comentarioCtrl,
                    maxLength: 500,
                    bottom: 22,
                    child: TextField(
                      controller: _comentarioCtrl,
                      maxLines: 4,
                      maxLength: 500,
                      decoration: InputDecoration(
                        hintText:
                            'O prestador foi incrível, chegou no horário e resolveu tudo em menos de uma hora. Recomendo!',
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textTertiary,
                          height: 1.5,
                        ),
                        filled: true,
                        fillColor: AppColors.background,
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
                          color: AppColors.primary,
                          width: 2,
                        ),
                      ),
                      counterStyle: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                    ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Botão enviar ──────────────────────────────────
          Container(
            padding: EdgeInsets.fromLTRB(
              24,
              14,
              24,
              MediaQuery.of(context).padding.bottom + 14,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _send,
                style: ElevatedButton.styleFrom(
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
                          color: AppColors.dark,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Enviar avaliação',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(
                            Icons.send_rounded,
                            size: 18,
                            color: AppColors.dark,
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
