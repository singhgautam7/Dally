import 'package:flutter/material.dart';

import 'app_button.dart';
import 'app_icon_button.dart';

enum _PillFill { solid, outline, danger }

/// Canonical primary, secondary outline, and danger action button backed by
/// [AppButton].
class PrimaryPill extends StatelessWidget {
  const PrimaryPill({
    super.key,
    required this.label,
    required this.onPressed,
    this.expand = true,
    this.enabled = true,
  }) : _fill = _PillFill.solid;

  const PrimaryPill.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.expand = true,
    this.enabled = true,
  }) : _fill = _PillFill.outline;

  const PrimaryPill.danger({
    super.key,
    required this.label,
    required this.onPressed,
    this.expand = true,
    this.enabled = true,
  }) : _fill = _PillFill.danger;

  final String label;
  final VoidCallback? onPressed;
  final bool expand;
  final bool enabled;
  final _PillFill _fill;

  @override
  Widget build(BuildContext context) {
    final kind = switch (_fill) {
      _PillFill.solid => AppButtonKind.filled,
      _PillFill.outline => AppButtonKind.outline,
      _PillFill.danger => AppButtonKind.danger,
    };
    return AppButton(
      label: label,
      kind: kind,
      onPressed: onPressed,
      fullWidth: expand,
      enabled: enabled,
    );
  }
}

/// Simple top-bar icon button with no circular background disc, backed by
/// [AppIconButtonKind.plain] with >= 48 dp hit target and spring press feedback.
class ChromeButton extends StatelessWidget {
  const ChromeButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    this.tooltip,
    this.enabled = true,
    this.iconSize = 20,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String semanticLabel;
  final String? tooltip;
  final bool enabled;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return AppIconButton(
      icon: icon,
      onPressed: enabled ? onTap : null,
      semanticLabel: semanticLabel,
      tooltipMessage: tooltip ?? semanticLabel,
      kind: AppIconButtonKind.plain,
      glyphSize: iconSize,
      enabled: enabled,
    );
  }
}

/// Step-back button paired with [OverflowButton] across game chrome headers.
class UndoButton extends StatelessWidget {
  const UndoButton({super.key, required this.onTap, required this.enabled});

  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) => ChromeButton(
        icon: Icons.undo_rounded,
        onTap: onTap,
        semanticLabel: enabled ? 'Undo' : 'Undo: disabled',
        tooltip: enabled ? 'Undo' : 'Undo: disabled',
        enabled: enabled,
        iconSize: 20,
      );
}

/// Three-dot pause/menu icon button shown in the top-right header of every game.
class OverflowButton extends StatelessWidget {
  const OverflowButton({
    super.key,
    required this.onTap,
    this.semanticLabel = 'Pause',
  });

  final VoidCallback onTap;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => ChromeButton(
        icon: Icons.more_vert_rounded,
        onTap: onTap,
        semanticLabel: semanticLabel,
        tooltip: semanticLabel,
        iconSize: 21,
      );
}
