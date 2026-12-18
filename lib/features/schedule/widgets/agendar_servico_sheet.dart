import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../orders/services/order_schedule_service.dart';
import '../../notifications/widgets/lembrete_agenda_sheet.dart';
import '../../notifications/providers/lembretes_agenda_provider.dart';
import '../models/schedule_event.dart';
import '../providers/schedule_provider.dart';
import 'schedule_sheet.dart';
import '../../../core/widgets/workin_icon.dart';

Future<bool?> showAgendarServicoSheet(
  BuildContext context, {
  required DateTime initialDate,
}) {
  return showScheduleSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => AgendarServicoSheet(initialDate: initialDate),
  );
}

class AgendarServicoSheet extends ConsumerStatefulWidget {
  final DateTime initialDate;

  const AgendarServicoSheet({super.key, required this.initialDate});

  @override
  ConsumerState<AgendarServicoSheet> createState() =>
      _AgendarServicoSheetState();
}

class _AgendarServicoSheetState extends ConsumerState<AgendarServicoSheet> {
  late DateTime _date;
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);
  String? _selectedId;
  final _minutosLembrete = ValueNotifier(30);
  bool _saving = false;

  @override
  void dispose() {
    _minutosLembrete.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _date = startOfDay(widget.initialDate);
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(schedulableOrdersProvider);
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 18, 20, bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Agendar serviço',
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
            const SizedBox(height: 4),
            const Text(
              'Escolha uma OS paga ou agende a partir de uma solicitação.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            ordersAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              ),
              error: (_, _) => const Text(
                'Não foi possível carregar as OS prontas para agendar.',
              ),
              data: (orders) {
                if (orders.isEmpty) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Nenhuma OS com pagamento confirmado. Aceite uma solicitação e aguarde o pagamento, ou abra as solicitações agora.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () {
                          final router = GoRouter.of(context);
                          Navigator.of(context).pop(false);
                          router.go('/provider/requests');
                        },
                        child: const Text('Abrir solicitações'),
                      ),
                    ],
                  );
                }
                return Column(
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue:
                          orders.any((order) => order.id == _selectedId)
                          ? _selectedId
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Ordem de serviço',
                      ),
                      items: orders
                          .map(
                            (order) => DropdownMenuItem(
                              value: order.id,
                              child: Text(
                                '${order.codigoOs} · ${order.servicoTitulo ?? 'Serviço'}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _selectedId = value),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const WorkinIcon(WorkinIcons.agenda),
              title: const Text('Data'),
              subtitle: Text(AppFormatters.date(_date)),
              onTap: _saving ? null : _pickDate,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const WorkinIcon(WorkinIcons.relogio),
              title: const Text('Horário'),
              subtitle: Text(_time.format(context)),
              onTap: _saving ? null : _pickTime,
            ),
            ValueListenableBuilder<int>(
              valueListenable: _minutosLembrete,
              builder: (_, minutos, _) => AgendaLembretePicker(
                minutos: minutos,
                enabled: !_saving,
                onChanged: (valor) => _minutosLembrete.value = valor,
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Agendando...' : 'Confirmar agendamento'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final hoje = startOfDay(DateTime.now());
    final ultimoDia = addCalendarDays(hoje, 365);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(hoje) ? hoje : _date,
      firstDate: hoje,
      lastDate: _date.isAfter(ultimoDia) ? _date : ultimoDia,
    );
    if (mounted && picked != null) setState(() => _date = startOfDay(picked));
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (mounted && picked != null) setState(() => _time = picked);
  }

  Future<void> _save() async {
    if (_saving) return;
    final orderId = _selectedId;
    if (orderId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione uma ordem de serviço.')),
      );
      return;
    }
    final scheduledAt = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );
    if (!scheduledAt.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escolha uma data e um horário futuros.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await patchOrderSchedule(orderId: orderId, scheduledAt: scheduledAt);
      if (!mounted) return;
      await ref
          .read(lembretesAgendaProvider.notifier)
          .definir(orderId, _minutosLembrete.value);
      if (!mounted) return;
      invalidateSchedule(ref);
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível agendar o serviço.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }
}
