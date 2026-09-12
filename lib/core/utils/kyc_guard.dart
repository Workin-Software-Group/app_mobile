import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_colors.dart';
import '../network/api_client.dart';

bool isKycRequiredError(Object error) =>
    error is ApiException && error.code == 'KYC_REQUIRED';

Future<void> showKycRequiredDialog(BuildContext context) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Verificação necessária',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
      content: const Text(
        'Você precisa verificar sua identidade (KYC) para continuar. '
        'Envie uma foto do seu documento e uma selfie para liberar essa ação.',
      ),
      actions: [
        TextButton(
          onPressed: () => ctx.pop(),
          child: const Text('Agora não'),
        ),
        ElevatedButton(
          onPressed: () {
            ctx.pop();
            ctx.push('/onboarding/kyc');
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text('Verificar agora'),
        ),
      ],
    ),
  );
}
