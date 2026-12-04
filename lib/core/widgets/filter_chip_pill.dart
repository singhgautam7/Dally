import 'package:flutter/widgets.dart';

import 'chips.dart';

/// Filter & quick-pick chip backed by [PillChip].
class FilterChipPill extends StatelessWidget {
  const FilterChipPill({
    super.key,
    required this.label,
    required this.selected,
    this.enabled = true,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PillChip(
        label: label,
        selected: selected,
        enabled: enabled,
        onTap: onTap,
      );
}
