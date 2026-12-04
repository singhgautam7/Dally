import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/motion/motion.dart';
import '../../../core/theme/dally_tokens.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/theme/spacing.dart';
import '../../../core/theme/type_scale.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_button.dart';

String motionLevelName(MotionLevel level) => switch (level) {
      MotionLevel.expressive => 'Expressive',
      MotionLevel.subtle => 'Subtle',
      MotionLevel.off => 'Off',
    };

String motionRowValue(
  MotionPreference pref,
  DeviceClass device, {
  required bool systemOff,
}) {
  if (systemOff) return 'Off (phone setting)';
  final auto = resolveMotionLevel(device);
  return switch (pref) {
    MotionPreference.auto => 'Auto (${motionLevelName(auto)})',
    MotionPreference.expressive => 'Expressive',
    MotionPreference.subtle => 'Subtle',
    MotionPreference.off => 'Off',
  };
}

/// Interactive Motion preference sheet with live pressable preview card and
/// four choices (`Auto`, `Expressive`, `Subtle`, `Off`).
Future<void> showMotionSheet(BuildContext context) => showAppBottomSheet<void>(
      context: context,
      title: 'Motion',
      description: 'How Dally responds when you tap, swipe, and navigate.',
      showClose: true,
      actions: AppButton(
        label: 'Done',
        onPressed: () => Navigator.of(context).pop(),
      ),
      builder: (context) => const _MotionSheetBody(),
    );

class _MotionSheetBody extends ConsumerWidget {
  const _MotionSheetBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(
      settingsControllerProvider.select((s) => (s.motionPreference, s.deviceClass)),
    );
    final ctl = ref.read(settingsControllerProvider.notifier);
    final sys = systemMotionOff(context);
    final effective = resolveMotionLevel(
      s.$2,
      pref: s.$1,
      systemOff: sys,
    );
    final autoLevel = resolveMotionLevel(s.$2);
    final autoDesc = sys
        ? 'Off while phone animations are turned off'
        : switch (autoLevel) {
            MotionLevel.expressive => 'Expressive on this device',
            MotionLevel.subtle => 'Subtle on devices with under 3.5 GB RAM',
            MotionLevel.off => 'Off',
          };
    final shown = sys ? MotionPreference.off : s.$1;

    void pick(MotionPreference pref) {
      DallyHaptics.tick();
      unawaited(ctl.setMotionPreference(pref));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MotionPreviewCard(level: effective, systemOff: sys),
        const Gap(Insets.s4),
        _MotionRadioRow(
          title: 'Auto',
          description: autoDesc,
          selected: shown == MotionPreference.auto,
          disabled: false,
          onTap: () => pick(MotionPreference.auto),
        ),
        _MotionRadioRow(
          title: 'Expressive',
          description: 'Springs, corner morphs, and theme ripples',
          selected: shown == MotionPreference.expressive,
          disabled: sys,
          onTap: () => pick(MotionPreference.expressive),
        ),
        _MotionRadioRow(
          title: 'Subtle',
          description: 'Short, damped motion for low-memory devices',
          selected: shown == MotionPreference.subtle,
          disabled: sys,
          onTap: () => pick(MotionPreference.subtle),
        ),
        _MotionRadioRow(
          title: 'Off',
          description: 'Instant snaps and direct state changes',
          selected: shown == MotionPreference.off,
          disabled: sys,
          onTap: () => pick(MotionPreference.off),
        ),
      ],
    );
  }
}

class _MotionPreviewCard extends StatelessWidget {
  const _MotionPreviewCard({required this.level, required this.systemOff});

  final MotionLevel level;
  final bool systemOff;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return MotionScope(
      level: level,
      systemOff: systemOff,
      child: Container(
        padding: const EdgeInsets.all(Insets.s4),
        decoration: BoxDecoration(
          color: t.surfaceAlt,
          borderRadius: Radii.containerBR,
          border: Border.all(color: t.border),
        ),
        child: Column(
          children: [
            Row(
              children: [
                ShapeLoader(size: 36, color: t.accent),
                const Gap.h(Insets.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tap to feel ${motionLevelName(level)}',
                        style: DallyType.bodyStrong.copyWith(color: t.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        switch (level) {
                          MotionLevel.expressive =>
                            'Spring bounce, corner morph, morphing loader',
                          MotionLevel.subtle =>
                            'Quick critically damped transitions',
                          MotionLevel.off => 'Animations disabled across screens',
                        },
                        style: DallyType.label.copyWith(
                          fontSize: 12,
                          color: t.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Gap(Insets.s3),
            AppButton(
              label: 'Press & hold sample',
              kind: AppButtonKind.tonal,
              compact: true,
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
  }
}

class _MotionRadioRow extends StatelessWidget {
  const _MotionRadioRow({
    required this.title,
    required this.description,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  final String title;
  final String description;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final row = Pressable(
      kind: PressKind.row,
      enabled: !disabled,
      child: Material(
        color: selected
            ? Color.lerp(t.surfaceAlt, t.accent, 0.14)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.cellBR,
          side: BorderSide(color: selected ? t.accent : Colors.transparent),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: disabled ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Insets.s3,
              vertical: 12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: DallyType.bodyStrong.copyWith(
                          color: disabled ? t.textFaint : t.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        description,
                        style: DallyType.label.copyWith(
                          fontSize: 12,
                          color: disabled ? t.textFaint : t.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Gap.h(Insets.s3),
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: disabled
                      ? t.textFaint
                      : (selected ? t.accent : t.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.s1),
      child: disabled ? Opacity(opacity: 0.45, child: row) : row,
    );
  }
}
