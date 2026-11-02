import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../constants/app_colors.dart';
import '../speech/voice_dictation.dart';
import 'workin_icon.dart';

ButtonStyle searchBarIconStyle({Color? color}) {
  return IconButton.styleFrom(
    foregroundColor: color,
    minimumSize: const Size(40, 40),
    maximumSize: const Size(40, 40),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    padding: EdgeInsets.zero,
    visualDensity: VisualDensity.compact,
  );
}

class VoiceInputButton extends StatefulWidget {
  final TextEditingController controller;
  final VoiceDictation? dictation;
  final ValueChanged<String>? onText;
  final ValueChanged<String>? onCompleted;
  final ValueChanged<bool>? onListeningChanged;
  final int maxLength;
  final double iconSize;
  final String tooltip;
  final String listeningTooltip;

  const VoiceInputButton({
    super.key,
    required this.controller,
    this.dictation,
    this.onText,
    this.onCompleted,
    this.onListeningChanged,
    this.maxLength = 300,
    this.iconSize = 20,
    this.tooltip = 'Ditar busca',
    this.listeningTooltip = 'Parar ditado',
  });

  @override
  State<VoiceInputButton> createState() => _VoiceInputButtonState();
}

class _VoiceInputButtonState extends State<VoiceInputButton> {
  late final VoiceDictation _dictation;
  bool _busy = false;

  bool get _listening => _dictation.isListening;

  @override
  void initState() {
    super.initState();
    _dictation = widget.dictation ?? DeviceVoiceDictation();
  }

  @override
  void dispose() {
    _dictation.cancel();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_busy) return;
    _busy = true;
    try {
      if (_listening) {
        await _dictation.stop();
        _notifyListening();
        return;
      }
      FocusManager.instance.primaryFocus?.unfocus();
      widget.onListeningChanged?.call(true);
      if (mounted) setState(() {});
      await _dictation.start(
        onPartial: _applyText,
        onDone: (text) {
          _applyText(text);
          _notifyListening();
          final query = text.trim();
          if (query.isNotEmpty) widget.onCompleted?.call(query);
        },
        onError: (message) {
          _notifyListening();
          _showError(message);
        },
      );
      _notifyListening();
    } finally {
      _busy = false;
    }
  }

  void _applyText(String text) {
    final clipped = text.length > widget.maxLength
        ? text.substring(0, widget.maxLength)
        : text;
    widget.controller.value = TextEditingValue(
      text: clipped,
      selection: TextSelection.collapsed(offset: clipped.length),
    );
    widget.onText?.call(clipped);
  }

  void _notifyListening() {
    if (mounted) setState(() {});
    widget.onListeningChanged?.call(_listening);
  }

  void _showError(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final openSettings = message.contains('configurações');
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 6),
          action: openSettings
              ? SnackBarAction(label: 'Abrir', onPressed: openAppSettings)
              : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final color = _listening ? AppColors.error : AppColors.primary;
    return IconButton(
      tooltip: _listening ? widget.listeningTooltip : widget.tooltip,
      onPressed: _toggle,
      style: searchBarIconStyle(color: color),
      icon: WorkinIcon(
        WorkinIcons.microfone,
        size: widget.iconSize,
        color: color,
      ),
    );
  }
}
