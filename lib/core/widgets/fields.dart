import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/dally_tokens.dart';
import '../theme/spacing.dart';
import '../theme/type_scale.dart';
import 'app_icon_button.dart';

/// Shared pill search input field with an accessible >= 48 dp clear button.
class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    required this.controller,
    this.focusNode,
    this.hintText = 'Search',
    this.onChanged,
    this.onSubmitted,
    this.onClear,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => Container(
        height: 44,
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: Radii.pillBR,
          border: Border.all(color: t.border),
        ),
        padding: const EdgeInsets.only(left: 14, right: 2),
        child: Row(
          children: [
            Icon(Icons.search_rounded, size: 18, color: t.textMuted),
            const Gap.h(Insets.s2),
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                textInputAction: TextInputAction.search,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                style: DallyType.body.copyWith(color: t.textPrimary),
                cursorColor: t.accent,
                decoration: InputDecoration(
                  hintText: hintText,
                  hintStyle: DallyType.body.copyWith(color: t.textFaint),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (value.text.isNotEmpty)
              AppIconButton(
                icon: Icons.close_rounded,
                semanticLabel: 'Clear search',
                glyphSize: 18,
                visualSize: 40,
                color: t.textMuted,
                onPressed: () {
                  controller.clear();
                  onChanged?.call('');
                  onClear?.call();
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Shared styled form/input field for names, numbers, and guesses across
/// setup & game screens.
class LabelledField extends StatelessWidget {
  const LabelledField({
    super.key,
    required this.controller,
    this.focusNode,
    this.label,
    this.hintText,
    this.errorText,
    this.prefixIcon,
    this.keyboardType,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.sentences,
    this.textInputAction = TextInputAction.done,
    this.maxLength,
    this.maxLines = 1,
    this.textAlign = TextAlign.start,
    this.style,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? label;
  final String? hintText;
  final String? errorText;
  final Widget? prefixIcon;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final TextInputAction textInputAction;
  final int? maxLength;
  final int maxLines;
  final TextAlign textAlign;
  final TextStyle? style;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (label != null) ...[
          Text(label!, style: DallyType.label.copyWith(color: t.textMuted)),
          const Gap(Insets.s1),
        ],
        TextField(
          controller: controller,
          focusNode: focusNode,
          autofocus: autofocus,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          textCapitalization: textCapitalization,
          textInputAction: textInputAction,
          maxLength: maxLength,
          maxLines: maxLines,
          textAlign: textAlign,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: style ?? DallyType.body.copyWith(color: t.textPrimary),
          cursorColor: t.accent,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: DallyType.body.copyWith(color: t.textFaint),
            errorText: errorText,
            counterText: '',
            prefixIcon: prefixIcon,
            filled: true,
            fillColor: t.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: Radii.cellBR,
              borderSide: BorderSide(color: t.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: Radii.cellBR,
              borderSide: BorderSide(color: t.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: Radii.cellBR,
              borderSide: BorderSide(color: t.accent, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: Radii.cellBR,
              borderSide: BorderSide(color: t.danger),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: Radii.cellBR,
              borderSide: BorderSide(color: t.danger, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
