import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/motion/haptics.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/motion/theme_ripple.dart';
import '../../../core/routing/routes.dart';
import '../../../core/storage/settings.dart';
import '../../../core/theme/accents.dart';
import '../../../core/theme/dally_tokens.dart';
import '../../../core/theme/palette.dart';
import '../../../core/theme/palettes.dart';
import '../../../core/theme/spacing.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/theme/type_scale.dart';
import '../../../core/widgets/dally_toggle.dart';
import '../../../core/widgets/floating_header.dart';
import '../../../core/widgets/generic_palette_preview.dart';
import '../../../core/widgets/segmented_toggle.dart';

/// Theme picker preserving Dally's grid of miniature palette previews while
/// adding Kuber / Mull System-Light-Dark mode, Expressive colours, Pure black,
/// zero paywall/PRO badges, 20 curated themes, Custom builder, and ThemeRipple.
class ThemePickerScreen extends ConsumerWidget {
  const ThemePickerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final triple = ref.watch(themeTripleProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    final currentPreset = triple.preset;
    final width = MediaQuery.sizeOf(context).width;
    final cols = width >= 840 ? 4 : (width >= 580 ? 3 : 2);

    return FloatingHeaderScaffold(
      title: 'Theme',
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          Insets.s4 + 2,
          66,
          Insets.s4 + 2,
          Insets.s6,
        ),
        children: [
          const _SectionLabel(title: 'MODE'),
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
          const Gap(Insets.s4),
          Builder(
            builder: (expCtx) => _ToggleCard(
              tokens: t,
              enabled: true,
              child: DallyToggle(
                title: 'Expressive colours',
                subtitle: 'Tint card surfaces softly toward the accent',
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
              enabled: triple.mode == DallyMode.dark,
              child: DallyToggle(
                title: 'Pure black',
                subtitle: triple.mode == DallyMode.dark
                    ? 'True black AMOLED background'
                    : 'Dark mode only',
                enabled: triple.mode == DallyMode.dark,
                value: triple.amoled,
                onChanged: (v) => ThemeRipple.run(
                  blackCtx,
                  () => controller.setAmoled(v),
                ),
              ),
            ),
          ),
          const Gap(Insets.s5),
          const _SectionLabel(title: 'PALETTES'),
          _PresetGrid(
            presets: DallyPalettes.presets,
            selectedId: currentPreset?.id,
            mode: triple.mode,
            amoled: triple.amoledActive,
            paletteStyle: triple.paletteStyle,
            highContrastText: triple.highContrastText,
            columns: cols,
            onPick: (cardCtx, p) {
              DallyHaptics.tick();
              ThemeRipple.run(
                cardCtx,
                () => controller.selectPreset(p, preserveMode: true),
              );
            },
          ),
          const Gap(Insets.s5),
          const _SectionLabel(title: 'OR BUILD ONE'),
          _CustomRow(
            current: ref.watch(paletteProvider),
            isCustom: currentPreset == null,
            onTap: () => context.push(Routes.themeCustom),
          ),
        ],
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

class _CustomRow extends StatelessWidget {
  const _CustomRow({
    required this.current,
    required this.isCustom,
    required this.onTap,
  });

  final Palette current;
  final bool isCustom;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      selected: isCustom,
      label: isCustom
          ? 'Custom, Mode, accent & surface, current theme'
          : 'Custom, Mode, accent & surface',
      child: Pressable(
        kind: PressKind.row,
        child: Material(
          color: t.surface,
          shape: RoundedRectangleBorder(
            borderRadius: Radii.containerBR,
            side: BorderSide(
              color: isCustom ? t.accent : t.border,
              width: isCustom ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              DallyHaptics.tick();
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Insets.s4,
                vertical: 14,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Custom',
                              style: DallyType.bodyStrong.copyWith(
                                fontSize: 15,
                                color: t.textPrimary,
                              ),
                            ),
                            if (isCustom) ...[
                              const Gap.h(Insets.s2),
                              Text(
                                'CURRENT',
                                style: DallyType.monoSm.copyWith(
                                  fontSize: 9,
                                  letterSpacing: 0.9,
                                  color: t.accent,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Mode, all 20 accents, pure black & contrast',
                          style: DallyType.body.copyWith(
                            fontSize: 12,
                            color: t.textFaint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isCustom) ...[
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: current.accent,
                        shape: BoxShape.circle,
                        border: Border.all(color: t.border),
                      ),
                    ),
                    const Gap.h(Insets.s2),
                    Icon(Icons.check_circle_rounded, size: 18, color: t.accent),
                  ] else
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: t.textFaint,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title});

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

class _PresetGrid extends StatelessWidget {
  const _PresetGrid({
    required this.presets,
    required this.selectedId,
    required this.mode,
    required this.amoled,
    required this.paletteStyle,
    required this.highContrastText,
    required this.columns,
    required this.onPick,
  });

  final List<ThemePreset> presets;
  final String? selectedId;
  final DallyMode mode;
  final bool amoled;
  final PaletteStyle paletteStyle;
  final bool highContrastText;
  final int columns;
  final void Function(BuildContext cardCtx, ThemePreset preset) onPick;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: Insets.s3,
        crossAxisSpacing: Insets.s3,
        childAspectRatio: 0.92,
      ),
      itemCount: presets.length,
      itemBuilder: (context, i) {
        final preset = presets[i];
        final palette = DallyPalettes.build(
          mode: mode,
          accentId: preset.accentId,
          amoled: amoled,
          tint: preset.tint,
          id: preset.id,
          name: preset.name,
          style: paletteStyle,
          highContrastText: highContrastText,
        );
        final selected = selectedId == preset.id;
        return Builder(
          builder: (cardCtx) => Pressable(
            kind: PressKind.card,
            onTap: () => onPick(cardCtx, preset),
            child: GenericPalettePreview(
              palette: palette,
              selected: selected,
              markCurrent: true,
            ),
          ),
        );
      },
    );
  }
}
