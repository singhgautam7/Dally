import 'package:flutter/material.dart';

import '../motion/haptics.dart';
import '../theme/dally_tokens.dart';
import '../theme/spacing.dart';
import '../theme/type_scale.dart';
import 'app_button.dart';

/// Shared transient feedback banner replacing raw `SnackBar` calls.
abstract final class AppSnackbar {
  static void show(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 3),
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final t = context.tokens;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          elevation: 2,
          duration: duration,
          backgroundColor: t.surfaceAlt,
          shape: RoundedRectangleBorder(
            borderRadius: Radii.containerBR,
            side: BorderSide(color: t.border),
          ),
          margin: const EdgeInsets.fromLTRB(
            Insets.s4,
            0,
            Insets.s4,
            Insets.s4,
          ),
          content: Row(
            children: [
              Expanded(
                child: Text(
                  message,
                  style: DallyType.body.copyWith(color: t.textPrimary),
                ),
              ),
              if (actionLabel != null && onAction != null)
                AppButton(
                  label: actionLabel,
                  kind: AppButtonKind.text,
                  fullWidth: false,
                  compact: true,
                  onPressed: () {
                    DallyHaptics.tick();
                    messenger.hideCurrentSnackBar();
                    onAction();
                  },
                ),
            ],
          ),
        ),
      );
  }
}
