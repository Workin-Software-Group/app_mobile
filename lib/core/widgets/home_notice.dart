import 'package:flutter/material.dart';
import 'workin_icon.dart';

class HomeNotice extends StatelessWidget {
  final String label;
  final WorkinIcons icon;
  final VoidCallback onTap;

  const HomeNotice({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      leading: WorkinIcon(icon),
      title: Text(label, style: const TextStyle(fontSize: 13)),
      trailing: const WorkinIcon(WorkinIcons.chevronDireita),
      onTap: onTap,
    ),
  );
}
