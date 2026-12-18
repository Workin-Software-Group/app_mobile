import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/workin_icon.dart';
import '../models/schedule_event.dart';
import 'schedule_shared_widgets.dart';

class AddBlockSheet extends StatefulWidget {
  final DateTime initialDate;

  const AddBlockSheet({super.key, required this.initialDate});

  @override
  State<AddBlockSheet> createState() => _AddBlockSheetState();
}

class _AddBlockSheetState extends State<AddBlockSheet> {
  late DateTime _date;
  TimeOfDay _start = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 12, minute: 0);
  bool _saving = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _date = startOfDay(widget.initialDate);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 18, 20, bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Bloquear agenda',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: 'Fechar',
                icon: const WorkinIcon(WorkinIcons.fechar),
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SchedulePickerTile(
            icon: WorkinIcons.agenda,
            label: 'Data',
            value: AppFormatters.date(_date),
            onTap: _saving ? null : _pickDate,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SchedulePickerTile(
                  icon: WorkinIcons.relogio,
                  label: 'Início',
                  value: _start.format(context),
                  onTap: _saving ? null : () => _pickTime(isStart: true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SchedulePickerTile(
                  icon: WorkinIcons.relogio,
                  label: 'Fim',
                  value: _end.format(context),
                  onTap: _saving ? null : () => _pickTime(isStart: false),
                ),
              ),
            ],
          ),
          if (_erro != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _erro!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const WorkinIcon(WorkinIcons.bloqueado),
            label: Text(_saving ? 'Salvando...' : 'Criar bloqueio'),
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    final hoje = startOfDay(DateTime.now());
    final primeiroDia = addCalendarDays(hoje, -365);
    final ultimoDia = addCalendarDays(hoje, 730);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: _date.isBefore(primeiroDia) ? _date : primeiroDia,
      lastDate: _date.isAfter(ultimoDia) ? _date : ultimoDia,
    );
    if (mounted && picked != null) {
      setState(() => _date = startOfDay(picked));
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
    );
    if (mounted && picked != null) {
      setState(() {
        if (isStart) {
          _start = picked;
        } else {
          _end = picked;
        }
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final start = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _start.hour,
      _start.minute,
    );
    final end = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _end.hour,
      _end.minute,
    );

    if (!end.isAfter(start)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('O fim deve ser depois do início.')),
      );
      return;
    }

    setState(() {
      _saving = true;
      _erro = null;
    });
    try {
      await ApiClient.dio.post(
        '/schedule/blocks',
        data: {
          'inicio': AppFormatters.toApiDateTime(start),
          'fim': AppFormatters.toApiDateTime(end),
        },
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _erro = ApiException.fromDio(e).message;
      });
    }
  }
}
