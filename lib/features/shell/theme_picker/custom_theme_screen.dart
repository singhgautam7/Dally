import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/motion/haptics.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/motion/theme_ripple.dart';
import '../../../core/storage/settings.dart';
import '../../../core/theme/accents.dart';
import '../../../core/theme/dally_tokens.dart';
import '../../../core/theme/palette.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/theme/spacing.dart';
import '../../../core/theme/type_scale.dart';
import '../../../core/widgets/dally_toggle.dart';
import '../../../core/widgets/floating_header.dart';
import '../../../core/widgets/generic_palette_preview.dart';
import '../../../core/widgets/segmented_toggle.dart';

/// Custom theme builder — System/Light/Dark mode, 20 accents, Expressive colours,
/// Pure black, High-contrast text, with circular [ThemeRipple] on every control.
class CustomThemeScreen extends ConsumerWidget {
  const CustomThemeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final triple = ref.watch(themeTripleProvider);
    final palette = ref.watch(paletteProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    final preset = triple.preset;
    final isDark = triple.mode == DallyMode.dark;

    return FloatingHeaderScaffold(
      title: 'Custom',
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          Insets.s4 + 2,
          66,
          Insets.s4 + 2,
          Insets.s6,
        ),
        children: [
          const _Label(title: 'PREVIEW'),
          _PreviewBanner(palette: palette, presetName: preset?.name),
          const Gap(Insets.s5),
          const _Label(title: 'MODE'),
          Builder(
            builder: (modeCtx) => SegmentedToggle<DallyThemeMode>(
              selected: triple.modePreference,
              options: const [
                SegmentedOption(value: DallyThemeMode.system, label: 'System'),
                SegmentedOption(value: DallyThemeMode.light, label: 'Light'),
                SegmentedOption(value: DallyThemeMode.dark, label: 'Dark'),
              ],
              onChanged: (m) => ThemeRipple.run(
                modeCtx,
                () => controller.setThemeModePreference(m),
              ),
            ),
          ),
          const Gap(Insets.s5),
          const _Label(title: 'ACCENT'),
          _AccentGrid(
            mode: triple.mode,
            selectedId: triple.accentId,
            onPick: (swatchCtx, id) {
              DallyHaptics.tick();
              ThemeRipple.run(swatchCtx, () => controller.setAccent(id));
            },
          ),
          const Gap(Insets.s5),
          const _Label(title: 'SURFACE & ACCESSIBILITY'),
          Builder(
            builder: (expCtx) => _ToggleCard(
              tokens: t,
              enabled: true,
              child: DallyToggle(
                title: 'Expressive colours',
                subtitle: 'Tint surfaces toward the selected accent',
                value: triple.paletteStyle == PaletteStyle.expressive,
                onChanged: (v) => ThemeRipple.run(
                  expCtx,
                  () => controller.setPaletteStyle(
                    v ? PaletteStyle.expressive : PaletteStyle.classic,
                  ),
                ),
              ),
            ),
          ),
          const Gap(Insets.s2),
          Builder(
            builder: (blackCtx) => _ToggleCard(
              tokens: t,
              enabled: isDark,
              child: DallyToggle(
                title: 'Pure black',
                subtitle: isDark
                    ? 'Drops the dark canvas to true black'
                    : 'Dark mode only',
                enabled: isDark,
                value: triple.amoled,
                onChanged: (v) => ThemeRipple.run(
                  blackCtx,
                  () => controller.setAmoled(v),
                ),
              ),
            ),
          ),
          const Gap(Insets.s2),
          Builder(
            builder: (hcCtx) => _ToggleCard(
              tokens: t,
              enabled: true,
              child: DallyToggle(
                title: 'High-contrast text',
                subtitle: 'Lifts muted captions and labels',
                value: triple.highContrastText,
                onChanged: (v) => ThemeRipple.run(
                  hcCtx,
                  () => controller.setHighContrastText(v),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewBanner extends StatelessWidget {
  const _PreviewBanner({required this.palette, required this.presetName});

  final Palette palette;
  final String? presetName;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      children: [
        SizedBox(
          width: 148,
          child: GenericPalettePreview(palette: palette, showLabel: false),
        ),
        const Gap.h(Insets.s4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                presetName == null ? 'Custom look' : 'Showing $presetName',
                style: DallyType.bodyStrong.copyWith(
                  fontSize: 16,
                  color: t.textPrimary,
                ),
              ),
              const Gap(Insets.s1),
              Text(
                presetName == null
                    ? 'MATCHES NO PRESET · SHOWN AS CUSTOM'
                    : 'APPLIES AS YOU TAP · NO SAVE BUTTON',
                style: DallyType.monoSm.copyWith(
                  fontSize: 10,
                  letterSpacing: 0.6,
                  color: t.textFaint,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.s2 + 2),
      child: Text(
        title,
        style: DallyType.label.copyWith(
          fontSize: 10,
          letterSpacing: 1.4,
          color: t.textFaint,
        ),
      ),
    );
  }
}

class _ToggleCard extends StatelessWidget {
  const _ToggleCard({
    required this.tokens,
    required this.enabled,
    required this.child,
  });

  final DallyTokens tokens;
  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Insets.s4,
          vertical: Insets.s1,
        ),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: Radii.containerBR,
          border: Border.all(color: tokens.border),
        ),
        child: child,
      );
}

class _AccentGrid extends StatelessWidget {
  const _AccentGrid({
    required this.mode,
    required this.selectedId,
    required this.onPick,
  });

  final DallyMode mode;
  final String selectedId;
  final void Function(BuildContext swatchCtx, String id) onPick;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(Insets.s3 + 2),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: Radii.containerBR,
        border: Border.all(color: t.border),
      ),
      child: Wrap(
        spacing: Insets.s3,
        runSpacing: Insets.s3,
        alignment: WrapAlignment.spaceEvenly,
        children: [
          for (final accent in kDallyAccents)
            Builder(
              builder: (swatchCtx) {
                final color = accent.resolve(mode);
                final selected = accent.id == selectedId;
                return Semantics(
                  button: true,
                  selected: selected,
                  label: accent.name,
                  child: Tooltip(
                    message: accent.name,
                    excludeFromSemantics: true,
                    child: Pressable(
                      kind: PressKind.iconButton,
                      onTap: () => onPick(swatchCtx, accent.id),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: selected
                                  ? Border.all(color: t.textPrimary, width: 2.5)
                                  : Border.all(color: t.border),
                            ),
                            child: selected
                                ? Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: bestForegroundOn(
                                      color,
                                      ink: kLightRamp.textPrimary,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
