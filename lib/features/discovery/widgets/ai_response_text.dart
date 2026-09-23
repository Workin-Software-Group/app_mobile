import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class AiResponseText extends StatelessWidget {
  final String text;

  const AiResponseText({required this.text, super.key});

  static String _clean(String value) => value
      .replaceAll(RegExp(r'\*\*|__|`'), '')
      .replaceFirst(RegExp(r'^#{1,6}\s*'), '')
      .trim();

  @override
  Widget build(BuildContext context) {
    final lines = text
        .split(RegExp(r'\r?\n'))
        .map(_clean)
        .where((line) => line.isNotEmpty)
        .toList(growable: false);
    final visibleLines = lines.isEmpty ? <String>[text.trim()] : lines;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < visibleLines.length; index++) ...[
          _AiResponseLine(text: visibleLines[index]),
          if (index < visibleLines.length - 1) const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _AiResponseLine extends StatelessWidget {
  final String text;

  const _AiResponseLine({required this.text});

  @override
  Widget build(BuildContext context) {
    final bulletMatch = RegExp(r'^(?:[-*•]|\d+[.)])\s+(.+)$').firstMatch(text);
    const style = TextStyle(
      fontSize: 15,
      height: 1.5,
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w500,
    );

    if (bulletMatch == null) return Text(text, style: style);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Icon(Icons.circle, size: 6, color: AppColors.primary),
        ),
        const SizedBox(width: 9),
        Expanded(child: Text(bulletMatch.group(1)!, style: style)),
      ],
    );
  }
}
