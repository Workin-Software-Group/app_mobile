import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../models/schedule_event.dart';
import '../providers/schedule_provider.dart';

/// A lista combinada mantém os dados antigos quando um refresh falha, então o
/// erro só fica visível por este aviso.
void listenScheduleRefreshErrors(
  WidgetRef ref,
  BuildContext context, {
  required bool isProvider,
}) {
  void onChange(
    AsyncValue<List<ScheduleEvent>>? previous,
    AsyncValue<List<ScheduleEvent>> next,
  ) {
    final refreshFailed =
        previous?.isLoading == true && next.hasError && next.hasValue;
    if (!refreshFailed) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Não foi possível atualizar a agenda.'),
          backgroundColor: AppColors.error,
          action: SnackBarAction(
            label: 'Tentar novamente',
            textColor: Colors.white,
            onPressed: () => invalidateSchedule(ref),
          ),
        ),
      );
  }

  ref.listen(scheduleOrdersProvider(isProvider), onChange);
  ref.listen(personalEventsFor(isProvider), onChange);
  if (isProvider) {
    ref.listen(blocksProvider, onChange);
  } else {
    ref.listen(clientRequestedEventsProvider, onChange);
  }
}
