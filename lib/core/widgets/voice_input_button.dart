import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  /// Mantém o texto já digitado e acrescenta o que foi falado.
  final bool append;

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
    this.append = false,
  });

  @override
  State<VoiceInputButton> createState() => _VoiceInputButtonState();
}

class _VoiceInputButtonState extends State<VoiceInputButton> {
  late final VoiceDictation _dictation;
  bool _busy = false;
  String _existing = '';
  String _lastWritten = '';
  Timer? _restoreTimer;
  bool _restoring = false;
  DateTime _protectUntil = DateTime.fromMillisecondsSinceEpoch(0);

  bool get _listening => _dictation.isListening;

  @override
  void initState() {
    super.initState();
    _dictation = widget.dictation ?? DeviceVoiceDictation();
    widget.controller.addListener(_keepDictatedText);
  }

  @override
  void dispose() {
    _restoreTimer?.cancel();
    widget.controller.removeListener(_keepDictatedText);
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
      await _releaseKeyboard();
      _existing = widget.append ? widget.controller.text.trimRight() : '';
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

  Future<void> _releaseKeyboard() async {
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
    } catch (_) {
      /* The keyboard connection may already be closed. */
    }
  }

  void _applyText(String text) {
    final spoken = text.trim();
    if (spoken.isEmpty) return;
    final combined = _existing.isEmpty ? spoken : '$_existing $spoken';
    final clipped = combined.length > widget.maxLength
        ? combined.substring(0, widget.maxLength)
        : combined;
    _write(clipped);
    widget.onText?.call(clipped);
    _restoreTimer?.cancel();
    _restoreTimer = Timer(const Duration(milliseconds: 250), () {
      if (!mounted || widget.controller.text == _lastWritten) return;
      _write(_lastWritten, protect: false);
    });
  }

  void _keepDictatedText() {
    if (_restoring || _lastWritten.isEmpty) return;
    if (DateTime.now().isAfter(_protectUntil)) return;
    if (widget.controller.text == _lastWritten) return;
    _write(_lastWritten, protect: false);
  }

  void _write(String text, {bool protect = true}) {
    _lastWritten = text;
    if (protect) {
      _protectUntil = DateTime.now().add(const Duration(milliseconds: 700));
    }
    _restoring = true;
    widget.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
      composing: TextRange.empty,
    );
    _restoring = false;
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

/// Microfone no canto inferior direito do campo.
///
/// O `suffixIcon` do Flutter centraliza o botão na altura do quadro.
class VoiceInputCorner extends StatelessWidget {
  static const gutter = BoxConstraints(minWidth: 44, minHeight: 44);
  static const spacer = SizedBox(width: 44, height: 44);

  final TextEditingController controller;
  final int maxLength;
  final String tooltip;
  final Widget child;
  final double bottom;

  const VoiceInputCorner({
    super.key,
    required this.controller,
    required this.maxLength,
    required this.child,
    this.tooltip = 'Ditar descrição',
    this.bottom = 2,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        Positioned(
          right: 2,
          bottom: bottom,
          child: VoiceInputButton(
            controller: controller,
            maxLength: maxLength,
            append: true,
            tooltip: tooltip,
          ),
        ),
      ],
    );
  }
}
