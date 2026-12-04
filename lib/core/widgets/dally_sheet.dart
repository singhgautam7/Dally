import 'package:flutter/material.dart';

import 'app_bottom_sheet.dart';

/// Opens Dally's shared modal bottom sheet route via [showAppBottomSheet].
Future<T?> showDallySheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  String? title,
  String? description,
  bool showClose = false,
  Widget? actions,
}) =>
    showAppBottomSheet<T>(
      context: context,
      builder: builder,
      isScrollControlled: isScrollControlled,
      title: title,
      description: description,
      showClose: showClose,
      actions: actions,
    );
