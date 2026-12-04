import 'package:flutter/material.dart';

import '../motion/motion_level.dart';
import '../motion/route_styles.dart';
import '../theme/dally_tokens.dart';
import '../theme/spacing.dart';
import '../theme/type_scale.dart';
import 'app_icon_button.dart';

/// Opens Dally's single modal bottom sheet container backed by Mull/Kuber's
/// spring sheet curve, scrim, drag handle, safe padding, and scrollable body.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  String? description,
  bool showClose = false,
  Widget? actions,
  bool isScrollControlled = true,
  bool isDismissible = true,
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      isDismissible: isDismissible,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: MotionTokens.sheetScrim),
      sheetAnimationStyle: sheetStyle(context),
      useSafeArea: true,
      builder: (ctx) => AppBottomSheet(
        title: title,
        description: description,
        showClose: showClose,
        actions: actions,
        child: builder(ctx),
      ),
    );

/// Shared modal bottom sheet frame.
class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    super.key,
    required this.child,
    this.title,
    this.description,
    this.showClose = false,
    this.actions,
  });

  final Widget child;
  final String? title;
  final String? description;
  final bool showClose;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final maxH = MediaQuery.sizeOf(context).height * 0.9;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border(top: BorderSide(color: t.border)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Gap(Insets.s2),
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: t.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                if (title != null || showClose) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Insets.s4,
                      Insets.s2,
                      Insets.s2,
                      0,
                    ),
                    child: Row(
                      children: [
                        if (title != null)
                          Expanded(
                            child: Text(
                              title!,
                              style: DallyType.heading.copyWith(
                                color: t.textPrimary,
                              ),
                            ),
                          )
                        else
                          const Spacer(),
                        if (showClose)
                          AppIconButton(
                            icon: Icons.close_rounded,
                            semanticLabel: 'Close',
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                      ],
                    ),
                  ),
                ],
                if (description != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Insets.s4,
                      Insets.s1,
                      Insets.s4,
                      Insets.s2,
                    ),
                    child: Text(
                      description!,
                      style: DallyType.label.copyWith(color: t.textMuted),
                    ),
                  ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      Insets.s4,
                      (title == null && description == null)
                          ? Insets.s3
                          : Insets.s2,
                      Insets.s4,
                      actions == null ? Insets.s4 : Insets.s2,
                    ),
                    child: child,
                  ),
                ),
                if (actions != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Insets.s4,
                      Insets.s2,
                      Insets.s4,
                      Insets.s3,
                    ),
                    child: actions,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
