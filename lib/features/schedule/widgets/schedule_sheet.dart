import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

const scheduleSheetShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
);

Future<T?> showScheduleSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: AppColors.surface,
    shape: scheduleSheetShape,
    builder: builder,
  );
}
