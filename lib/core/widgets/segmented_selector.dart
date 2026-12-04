import 'package:flutter/widgets.dart';

import 'segmented_toggle.dart';

/// Horizontal mutually-exclusive pill selector backed by [SegmentedToggle].
class SegmentedSelector<T> extends StatelessWidget {
  const SegmentedSelector({
    super.key,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onSelect,
  });

  final List<T> options;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) => SegmentedToggle<T>(
        options: [
          for (final o in options) SegmentedOption(value: o, label: labelOf(o)),
        ],
        selected: selected,
        onChanged: onSelect,
      );
}
