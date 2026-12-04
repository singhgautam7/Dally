import 'package:flutter/material.dart';

import 'app_icon_button.dart';

/// Circular mode toggle (flag/notes) backed by [AppIconButton].
class RoundActionButton extends StatelessWidget {
  const RoundActionButton({
    super.key,
    required this.icon,
    required this.active,
    required this.onTap,
    required this.semanticLabel,
    this.size = 56,
  });

  final IconData icon;
  final bool active;
  final VoidCallback onTap;
  final String semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) => AppIconButton(
        icon: icon,
        onPressed: onTap,
        semanticLabel: semanticLabel,
        kind: active ? AppIconButtonKind.filled : AppIconButtonKind.surface,
        visualSize: size,
        glyphSize: 22,
      );
}
