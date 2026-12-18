import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/workin_icon.dart';
import '../../notifications/models/notificacao_prefs.dart';
import '../../notifications/providers/lembretes_agenda_provider.dart';
import '../../notifications/widgets/lembrete_agenda_sheet.dart';
import '../models/schedule_event.dart';
import '../providers/schedule_provider.dart';
import 'schedule_shared_widgets.dart';
import 'schedule_sheet.dart';

Future<DateTime?> showPersonalEventEditor(
  BuildContext context, {
  required DateTime inicio,
  ScheduleEvent? event,
  bool isProvider = true,
}) => showScheduleSheet<DateTime>(
  context: context,
  isScrollControlled: true,
  dismissible: false,
  builder: (_) => _PersonalEventEditor(
    inicio: inicio,
    event: event,
    isProvider: isProvider,
  ),
);

Future<void> showPersonalEventDetails(
  BuildContext context,
  ScheduleEvent event, {
  bool isProvider = true,
}) => showScheduleSheet<void>(
  context: context,
  isScrollControlled: true,
  dismissible: false,
  builder: (_) => _PersonalEventDetails(event: event, isProvider: isProvider),
);

String _eventPath(ScheduleEvent event, bool isProvider) =>
    '${personalEventsPath(isProvider)}/${Uri.encodeComponent(event.id)}';

class _PersonalEventEditor extends ConsumerStatefulWidget {
  final DateTime inicio;
  final ScheduleEvent? event;
  final bool isProvider;

  const _PersonalEventEditor({
    required this.inicio,
    required this.isProvider,
    this.event,
  });

  @override
  ConsumerState<_PersonalEventEditor> createState() =>
      _PersonalEventEditorState();
}

class _PersonalEventEditorState extends ConsumerState<_PersonalEventEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _titulo;
  late final TextEditingController _local;
  late final TextEditingController _descricao;
  late DateTime _inicio;
  late DateTime _fim;
  late bool _diaInteiro;
  late final ValueNotifier<int> _minutosLembrete;
  bool _salvando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    final event = widget.event;
    _titulo = TextEditingController(text: event?.titulo);
    _local = TextEditingController(text: event?.local);
    _descricao = TextEditingController(text: event?.descricao);
    _inicio = event?.inicio ?? widget.inicio;
    _fim = event?.fim ?? _inicio.add(const Duration(hours: 1));
    _diaInteiro = event?.diaInteiro ?? false;
    if (_diaInteiro) _fim = _fim.subtract(const Duration(microseconds: 1));
    _minutosLembrete = ValueNotifier(30);
    if (event != null) {
      ref.read(lembretesAgendaProvider.notifier).minutosDe(event.id).then((
        minutos,
      ) {
        if (mounted && minutos != null) _minutosLembrete.value = minutos;
      });
    }
  }

  @override
  void dispose() {
    _titulo.dispose();
    _local.dispose();
    _descricao.dispose();
    _minutosLembrete.dispose();
    super.dispose();
  }

  Future<void> _escolherData({required bool inicio}) async {
    final atual = inicio ? _inicio : _fim;
    final primeiroDia = DateTime(1900);
    final ultimoDia = DateTime(2200, 12, 31);
    final data = await showDatePicker(
      context: context,
      initialDate: atual,
      firstDate: atual.isBefore(primeiroDia) ? atual : primeiroDia,
      lastDate: atual.isAfter(ultimoDia) ? atual : ultimoDia,
      helpText: inicio ? 'Data de início' : 'Data de fim',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (!mounted || data == null) return;
    _alterarHorario(
      DateTime(data.year, data.month, data.day, atual.hour, atual.minute),
      inicio: inicio,
    );
  }

  Future<void> _escolherHora({required bool inicio}) async {
    final atual = inicio ? _inicio : _fim;
    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(atual),
      helpText: inicio ? 'Hora de início' : 'Hora de fim',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
      hourLabelText: 'Hora',
      minuteLabelText: 'Minuto',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (!mounted || hora == null) return;
    _alterarHorario(
      DateTime(atual.year, atual.month, atual.day, hora.hour, hora.minute),
      inicio: inicio,
    );
  }

  void _alterarHorario(DateTime data, {required bool inicio}) {
    setState(() {
      _erro = null;
      if (inicio) {
        final duracao = _fim.difference(_inicio);
        if (_diaInteiro) {
          final dias = DateTime.utc(_fim.year, _fim.month, _fim.day)
              .difference(
                DateTime.utc(_inicio.year, _inicio.month, _inicio.day),
              )
              .inDays;
          _fim = addCalendarDays(data, dias < 0 ? 0 : dias);
        } else {
          _fim = data.add(
            duracao > Duration.zero ? duracao : const Duration(hours: 1),
          );
        }
        _inicio = data;
      } else {
        _fim = data;
      }
    });
  }

  void _alterarDiaInteiro(bool valor) {
    setState(() {
      _diaInteiro = valor;
      _erro = null;
      if (valor && _fim == startOfDay(_fim) && _fim.isAfter(_inicio)) {
        _fim = _fim.subtract(const Duration(microseconds: 1));
      } else if (!valor) {
        _inicio = DateTime(_inicio.year, _inicio.month, _inicio.day, 9);
        _fim = DateTime(_fim.year, _fim.month, _fim.day, 10);
      }
    });
  }

  Future<void> _salvar() async {
    if (_salvando || !_form.currentState!.validate()) return;
    final inicio = _diaInteiro ? startOfDay(_inicio) : _inicio;
    final fim = _diaInteiro ? addCalendarDays(_fim, 1) : _fim;
    if (!fim.isAfter(inicio)) {
      setState(() => _erro = 'O fim deve ser depois do início.');
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      final dados = {
        'titulo': _titulo.text.trim(),
        'local': _local.text.trim(),
        'descricao': _descricao.text.trim(),
        'dia_inteiro': _diaInteiro,
        'inicio': AppFormatters.toApiDateTime(inicio),
        'fim': AppFormatters.toApiDateTime(fim),
      };
      final event = widget.event;
      String? id = event?.id;
      if (event == null) {
        final res = await ApiClient.dio.post(
          personalEventsPath(widget.isProvider),
          data: dados,
        );
        id = idDeRecursoNaResposta(res.data);
      } else {
        await ApiClient.dio.put(
          _eventPath(event, widget.isProvider),
          data: dados,
        );
      }
      if (!mounted) return;
      ref.invalidate(personalEventsFor(widget.isProvider));
      id ??= await _idDoEventoCriado(
        titulo: dados['titulo'] as String,
        inicio: inicio,
      );
      if (id != null) {
        await ref
            .read(lembretesAgendaProvider.notifier)
            .definir(id, _minutosLembrete.value);
      }
      if (!mounted) return;
      Navigator.pop(context, inicio);
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _salvando = false;
        _erro = e.response?.statusCode == 404 && widget.event == null
            ? 'A criação de compromissos ainda não está disponível no servidor.'
            : ApiException.fromDio(e).message;
      });
    }
  }

  Future<String?> _idDoEventoCriado({
    required String titulo,
    required DateTime inicio,
  }) async {
    try {
      final lista = await ref.read(personalEventsFor(widget.isProvider).future);
      for (final evento in lista) {
        if (evento.titulo == titulo &&
            evento.inicio.year == inicio.year &&
            evento.inicio.month == inicio.month &&
            evento.inicio.day == inicio.day &&
            evento.inicio.hour == inicio.hour &&
            evento.inicio.minute == inicio.minute) {
          return evento.id;
        }
      }
    } catch (_) {}
    return null;
  }

  Widget _periodo(String rotulo, DateTime data, {required bool inicio}) {
    return Row(
      children: [
        Expanded(
          child: SchedulePickerTile(
            icon: WorkinIcons.agenda,
            label: rotulo,
            value: AppFormatters.date(data),
            onTap: _salvando ? null : () => _escolherData(inicio: inicio),
          ),
        ),
        if (!_diaInteiro) ...[
          const SizedBox(width: 8),
          Expanded(
            child: SchedulePickerTile(
              icon: WorkinIcons.relogio,
              label: 'Hora de ${rotulo.toLowerCase()}',
              value: AppFormatters.time(data),
              onTap: _salvando ? null : () => _escolherHora(inicio: inicio),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_salvando,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _EventSheetTitle(
                  titulo: widget.event == null
                      ? 'Novo compromisso'
                      : 'Editar compromisso',
                  salvando: _salvando,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titulo,
                  enabled: !_salvando,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: 'Título',
                    counterText: '',
                  ),
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.sentences,
                  validator: (valor) => valor == null || valor.trim().isEmpty
                      ? 'Informe o título.'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _local,
                  enabled: !_salvando,
                  maxLength: 250,
                  decoration: const InputDecoration(
                    labelText: 'Local ou link (opcional)',
                    counterText: '',
                  ),
                  textInputAction: TextInputAction.next,
                ),
                SwitchListTile(
                  title: const Text('Dia inteiro'),
                  contentPadding: EdgeInsets.zero,
                  value: _diaInteiro,
                  onChanged: _salvando ? null : _alterarDiaInteiro,
                ),
                _periodo('Início', _inicio, inicio: true),
                const SizedBox(height: 8),
                _periodo('Fim', _fim, inicio: false),
                const SizedBox(height: 8),
                ValueListenableBuilder<int>(
                  valueListenable: _minutosLembrete,
                  builder: (_, minutos, _) => AgendaLembretePicker(
                    minutos: minutos,
                    enabled: !_salvando,
                    onChanged: (valor) => _minutosLembrete.value = valor,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descricao,
                  enabled: !_salvando,
                  maxLength: 2000,
                  minLines: 2,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Observações (opcional)',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'O período fica reservado na agenda. Os detalhes são visíveis só para você.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (_erro != null) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _erro!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _salvando ? null : _salvar,
                  child: Text(_salvando ? 'Salvando…' : 'Salvar compromisso'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PersonalEventDetails extends ConsumerStatefulWidget {
  final ScheduleEvent event;
  final bool isProvider;

  const _PersonalEventDetails({required this.event, required this.isProvider});

  @override
  ConsumerState<_PersonalEventDetails> createState() =>
      _PersonalEventDetailsState();
}

class _PersonalEventDetailsState extends ConsumerState<_PersonalEventDetails> {
  bool _excluindo = false;
  String? _erro;

  Future<void> _excluir() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir compromisso?'),
        content: const Text('O horário será liberado na agenda.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (!mounted || confirmar != true) return;
    setState(() {
      _excluindo = true;
      _erro = null;
    });
    try {
      await ApiClient.dio.delete(_eventPath(widget.event, widget.isProvider));
      if (!mounted) return;
      await ref.read(lembretesAgendaProvider.notifier).remover(widget.event.id);
      if (!mounted) return;
      ref.invalidate(personalEventsFor(widget.isProvider));
      Navigator.pop(context);
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _excluindo = false;
        _erro = ApiException.fromDio(e).message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final ultimoDia = event.fim.subtract(const Duration(microseconds: 1));
    final periodo = event.diaInteiro
        ? sameDay(event.inicio, ultimoDia)
              ? 'Dia inteiro · ${AppFormatters.date(event.inicio)}'
              : 'Dia inteiro · ${AppFormatters.date(event.inicio)} a ${AppFormatters.date(ultimoDia)}'
        : '${AppFormatters.dateTime(event.inicio)} a ${AppFormatters.dateTime(event.fim)}';
    return PopScope(
      canPop: !_excluindo,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _EventSheetTitle(
                titulo: 'Compromisso pessoal',
                salvando: _excluindo,
              ),
              const SizedBox(height: 8),
              Text(
                event.titulo,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                periodo,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              AgendaLembretePicker(
                minutos:
                    ref.watch(lembretesAgendaProvider)[event.id] ??
                    kLembreteAgendaDesligado,
                enabled: !_excluindo,
                onChanged: (minutos) => ref
                    .read(lembretesAgendaProvider.notifier)
                    .definir(event.id, minutos),
              ),
              if (event.local case final local?) ...[
                const SizedBox(height: 16),
                const Text(
                  'Local ou link',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                SelectableText(local),
              ],
              if (event.descricao case final descricao?) ...[
                const SizedBox(height: 16),
                const Text(
                  'Observações',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                SelectableText(descricao),
              ],
              if (_erro != null) ...[
                const SizedBox(height: 12),
                Text(_erro!, style: const TextStyle(color: AppColors.error)),
              ],
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: _excluindo ? null : _excluir,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.error,
                    ),
                    child: Text(_excluindo ? 'Excluindo…' : 'Excluir'),
                  ),
                  FilledButton(
                    onPressed: _excluindo
                        ? null
                        : () async {
                            final editado = await showPersonalEventEditor(
                              context,
                              inicio: event.inicio,
                              event: event,
                              isProvider: widget.isProvider,
                            );
                            if (context.mounted && editado != null) {
                              Navigator.pop(context);
                            }
                          },
                    child: const Text('Editar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EventSheetTitle extends StatelessWidget {
  final String titulo;
  final bool salvando;

  const _EventSheetTitle({required this.titulo, required this.salvando});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          titulo,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
      IconButton(
        tooltip: 'Fechar',
        onPressed: salvando ? null : () => Navigator.pop(context),
        icon: const WorkinIcon(WorkinIcons.fechar),
      ),
    ],
  );
}
