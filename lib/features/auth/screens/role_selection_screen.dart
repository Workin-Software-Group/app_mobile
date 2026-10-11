import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../providers/auth_provider.dart';
import '../../../core/widgets/workin_icon.dart';

class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  ConsumerState<RoleSelectionScreen> createState() =>
      _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  String _selectedRole = 'CLIENTE';

  void _confirm() {
    final usuario = ref.read(currentUserProvider);
    if (usuario == null) {
      context.go('/login');
      return;
    }
    if (_selectedRole == 'PRESTADOR' && !usuario.isPrestador) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil de prestador não disponível.')),
      );
      return;
    }
    if (_selectedRole == 'CLIENTE' && !usuario.isCliente) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil de cliente não disponível.')),
      );
      return;
    }

    ref.read(authProvider.notifier).switchRole(_selectedRole);
    if (_selectedRole == 'PRESTADOR') {
      context.go('/provider');
    } else {
      context.go(
        usuario.onboardingClienteConcluido
            ? '/client'
            : '/onboarding/client-basic-profile',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 32),
              Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: const WorkinIcon(
                      WorkinIcons.voltar,
                      size: 20,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: List.generate(
                      3,
                      (i) => Container(
                        width: i == 0 ? 24 : 8,
                        height: 8,
                        margin: const EdgeInsets.only(left: 4),
                        decoration: BoxDecoration(
                          color: i == 0 ? AppColors.primary : AppColors.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              const Text(
                'Como você quer\nusar o Workin?',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Você pode mudar isso a qualquer momento.',
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 32),
              _RoleCard(
                title: 'Quero contratar serviços',
                subtitle:
                    'Encontre profissionais perto de você, peça orçamentos e contrate em poucos toques.',
                icon: WorkinIcons.buscar,
                value: 'CLIENTE',
                groupValue: _selectedRole,
                badge: 'MAIS USADO',
                onTap: () => setState(() => _selectedRole = 'CLIENTE'),
              ),
              const SizedBox(height: 12),
              _RoleCard(
                title: 'Quero oferecer serviços',
                subtitle:
                    'Crie seu perfil profissional, receba pedidos na sua área e ganhe avaliações.',
                icon: WorkinIcons.reparos,
                value: 'PRESTADOR',
                groupValue: _selectedRole,
                onTap: () => setState(() => _selectedRole = 'PRESTADOR'),
              ),
              const Spacer(),
              AppButton(label: 'Continuar →', onPressed: _confirm),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final WorkinIcons icon;
  final String value;
  final String groupValue;
  final String? badge;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.value,
    required this.groupValue,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final selected = value == groupValue;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: selected ? AppColors.dark : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.dark : AppColors.border,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(14),
              ),
              child: WorkinIcon(
                icon,
                color: selected ? AppColors.dark : AppColors.textSecondary,
                size: 26,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (badge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            badge!,
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: AppColors.dark,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: selected
                          ? Colors.white60
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
