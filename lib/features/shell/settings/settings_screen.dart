import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/motion/haptics.dart';
import '../../../core/motion/motion_level.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/dally_tokens.dart';
import '../../../core/theme/spacing.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/theme/type_scale.dart';
import '../../../core/widgets/dally_toggle.dart';
import '../../../core/widgets/floating_header.dart';
import '../../../core/widgets/generic_palette_preview.dart';
import 'floating_header_sheet.dart';
import 'motion_sheet.dart';

/// Settings screen using granular watches, floating pill header, Appearance
/// (Theme, Floating header, Motion), Gameplay (Haptics, Sound), and About.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final palette = ref.watch(paletteProvider);
    final controller = ref.read(settingsControllerProvider.notifier);

    final hapticsEnabled = ref.watch(
      settingsControllerProvider.select((s) => s.hapticsEnabled),
    );
    final soundEnabled = ref.watch(
      settingsControllerProvider.select((s) => s.soundEnabled),
    );
    final motionPref = ref.watch(
      settingsControllerProvider.select((s) => s.motionPreference),
    );
    final deviceClass = ref.watch(
      settingsControllerProvider.select((s) => s.deviceClass),
    );
    final headerMode = ref.watch(floatingHeaderModeProvider);
    final sysMotionOff = systemMotionOff(context);

    return FloatingHeaderScaffold(
      title: 'Settings',
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          Insets.s4 + 2,
          68,
          Insets.s4 + 2,
          Insets.s6,
        ),
        children: [
          const _SectionLabel(title: 'APPEARANCE'),
          _Row(
            tokens: t,
            onTap: () => context.push(Routes.theme),
            child: LayoutBuilder(
              builder: (context, constraints) => Row(
                children: [
                  Expanded(
                    child: Text(
                      'Theme',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DallyType.body.copyWith(color: t.textPrimary),
                    ),
                  ),
                  const Gap.h(Insets.s2),
                  SizedBox(
                    width: 68,
                    height: 52,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        width: 148,
                        child: GenericPalettePreview(
                          palette: palette,
                          showLabel: false,
                        ),
                      ),
                    ),
                  ),
                  const Gap.h(Insets.s2 + 2),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * 0.34,
                    ),
                    child: Text(
                      palette.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: DallyType.body.copyWith(
                        fontSize: 13,
                        color: t.textMuted,
                      ),
                    ),
                  ),
                  const Gap.h(Insets.s1),
                  Icon(Icons.chevron_right_rounded, size: 18, color: t.textFaint),
                ],
              ),
            ),
          ),
          _NavValueRow(
            title: 'Floating header',
            value: floatingHeaderModeName(headerMode),
            tokens: t,
            onTap: () => showFloatingHeaderSheet(context),
          ),
          _NavValueRow(
            title: 'Motion',
            value: motionRowValue(
              motionPref,
              deviceClass,
              systemOff: sysMotionOff,
            ),
            tokens: t,
            last: true,
            onTap: () => showMotionSheet(context),
          ),
          const Gap(Insets.s6),
          const _SectionLabel(title: 'GAMEPLAY'),
          _Row(
            tokens: t,
            child: DallyToggle(
              title: 'Haptics',
              value: hapticsEnabled,
              onChanged: controller.setHaptics,
            ),
          ),
          _Row(
            tokens: t,
            last: true,
            child: DallyToggle(
              title: 'Sound',
              subtitle: 'Dice and coin effects',
              value: soundEnabled,
              onChanged: controller.setSound,
            ),
          ),
          const Gap(Insets.s6),
          const _SectionLabel(title: 'ABOUT'),
          _Row(
            tokens: t,
            last: true,
            onTap: () => context.push(Routes.about),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'About Dally',
                    style: DallyType.body.copyWith(color: t.textPrimary),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 18, color: t.textFaint),
              ],
            ),
          ),
        ],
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
      padding: const EdgeInsets.only(bottom: Insets.s2),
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

class _NavValueRow extends StatelessWidget {
  const _NavValueRow({
    required this.title,
    required this.value,
    required this.tokens,
    required this.onTap,
    this.last = false,
  });

  final String title;
  final String value;
  final DallyTokens tokens;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) => _Row(
        tokens: tokens,
        last: last,
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DallyType.body.copyWith(color: tokens.textPrimary),
                ),
              ),
              const Gap.h(Insets.s3),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.52),
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: DallyType.body.copyWith(
                    fontSize: 13,
                    color: tokens.textMuted,
                  ),
                ),
              ),
              const Gap.h(Insets.s1),
              Icon(Icons.chevron_right_rounded, size: 18, color: tokens.textFaint),
            ],
          ),
        ),
      );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.tokens,
    required this.child,
    this.onTap,
    this.last = false,
  });

  final DallyTokens tokens;
  final Widget child;
  final VoidCallback? onTap;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = tokens;
    final box = Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: t.surfaceAlt)),
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Pressable(
      kind: PressKind.row,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            DallyHaptics.tick();
            onTap!();
          },
          child: box,
        ),
      ),
    );
  }
}
