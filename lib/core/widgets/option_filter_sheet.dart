import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'voice_input_button.dart';
import 'workin_icon.dart';

class FilterTuneButton extends StatelessWidget {
  final bool active;
  final VoidCallback onPressed;
  final String tooltip;

  const FilterTuneButton({
    super.key,
    required this.active,
    required this.onPressed,
    this.tooltip = 'Filtrar',
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: searchBarIconStyle(color: active ? AppColors.primary : null),
      icon: const WorkinIcon(WorkinIcons.filtros, size: 22),
    );
  }
}

Future<String?> showOptionFilterSheet({
  required BuildContext context,
  required String sectionLabel,
  required String selected,
  required List<(String, String)> options,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _OptionFilterSheet(
      sectionLabel: sectionLabel,
      selected: selected,
      options: options,
    ),
  );
}

class _OptionFilterSheet extends StatefulWidget {
  final String sectionLabel;
  final String selected;
  final List<(String, String)> options;

  const _OptionFilterSheet({
    required this.sectionLabel,
    required this.selected,
    required this.options,
  });

  @override
  State<_OptionFilterSheet> createState() => _OptionFilterSheetState();
}

class _OptionFilterSheetState extends State<_OptionFilterSheet> {
  late final ValueNotifier<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = ValueNotifier(widget.selected);
  }

  @override
  void dispose() {
    _selected.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Text(
                  'Filtros',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => _selected.value = '',
                  child: const Text(
                    'Limpar tudo',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                widget.sectionLabel,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textTertiary,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ValueListenableBuilder<String>(
              valueListenable: _selected,
              builder: (context, selected, _) {
                if (widget.options.length <= 4) {
                  return Row(
                    children: [
                      for (
                        var index = 0;
                        index < widget.options.length;
                        index++
                      ) ...[
                        if (index > 0) const SizedBox(width: 8),
                        Expanded(
                          child: _OptionFilterButton(
                            label: widget.options[index].$2,
                            selected: selected == widget.options[index].$1,
                            onTap: () =>
                                _selected.value = widget.options[index].$1,
                          ),
                        ),
                      ],
                    ],
                  );
                }
                return Column(
                  children: [
                    for (
                      var index = 0;
                      index < widget.options.length;
                      index += 2
                    ) ...[
                      if (index > 0) const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _OptionFilterButton(
                              label: widget.options[index].$2,
                              selected: selected == widget.options[index].$1,
                              onTap: () =>
                                  _selected.value = widget.options[index].$1,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: index + 1 < widget.options.length
                                ? _OptionFilterButton(
                                    label: widget.options[index + 1].$2,
                                    selected:
                                        selected ==
                                        widget.options[index + 1].$1,
                                    onTap: () => _selected.value =
                                        widget.options[index + 1].$1,
                                  )
                                : const SizedBox(height: 36),
                          ),
                        ],
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, bottom + 12),
            child: Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(_selected.value),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Aplicar filtros',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionFilterButton extends StatelessWidget {
  static const _label = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: AppColors.textSecondary,
  );
  static const _labelSelected = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: Colors.white,
  );

  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _OptionFilterButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        height: 36,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.dark : AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.dark : AppColors.border,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: selected ? _labelSelected : _label,
        ),
      ),
    );
  }
}
