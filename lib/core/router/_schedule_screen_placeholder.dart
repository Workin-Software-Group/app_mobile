import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_colors.dart';

class SchedulePlaceholderScreen extends StatelessWidget {
  const SchedulePlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Agenda'), leading: BackButton(onPressed: () => context.pop())),
      body: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.calendar_today_rounded, size: 64, color: AppColors.border),
            SizedBox(height: 12),
            Text('Agenda em desenvolvimento', style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
