import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_version.dart';
import '../../../core/game/game_registry.dart';
import '../../../core/motion/haptics.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/platform/platform_bridge.dart';
import '../../../core/theme/dally_tokens.dart';
import '../../../core/theme/spacing.dart';
import '../../../core/theme/type_scale.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/floating_header.dart';

/// About Dally — offline guarantees, version, store/share actions, privacy, credits.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final catalogueLine = ref.watch(catalogueLineProvider);

    return FloatingHeaderScaffold(
      title: 'About',
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          Insets.s4 + 2,
          68,
          Insets.s4 + 2,
          Insets.s6,
        ),
        children: [
          Center(
            child: Column(
              children: [
                Text(
                  'Dally',
                  style: DallyType.displayLg.copyWith(
                    fontSize: 32,
                    color: t.textPrimary,
                  ),
                ),
                const Gap(Insets.s1),
                Text(
                  'Version $appVersion',
                  style: DallyType.monoSm.copyWith(
                    fontSize: 12,
                    color: t.textMuted,
                  ),
                ),
                const Gap(Insets.s2),
                Text(
                  catalogueLine,
                  style: DallyType.body.copyWith(
                    fontSize: 13,
                    color: t.textFaint,
                  ),
                ),
              ],
            ),
          ),
          const Gap(Insets.s6),
          _OfflineCard(tokens: t),
          const Gap(Insets.s5),
          _LinkRow(
            title: 'Rate Dally',
            tokens: t,
            onTap: () async {
              final opened = await PlatformBridge.openStore();
              if (!opened && context.mounted) {
                AppSnackbar.show(
                  context,
                  'Play Store is not available on this device.',
                );
              }
            },
          ),
          _LinkRow(
            title: 'Share Dally',
            tokens: t,
            onTap: () async {
              final shared = await PlatformBridge.shareText(
                'Dally — $catalogueLine (100% offline, zero ads).',
                subject: 'Dally',
              );
              if (!shared && context.mounted) {
                AppSnackbar.show(
                  context,
                  'No share sheet available on this device.',
                );
              }
            },
          ),
          _LinkRow(
            title: 'Privacy policy',
            tokens: t,
            onTap: () => _showInfo(context, 'Privacy policy', _privacyText),
          ),
          _LinkRow(
            title: 'Credits',
            tokens: t,
            last: true,
            onTap: () => _showInfo(context, 'Credits', _creditsText),
          ),
          const Gap(Insets.s6),
          Center(
            child: Text(
              'Made for long queues and short breaks.',
              style: DallyType.body.copyWith(fontSize: 12, color: t.textFaint),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showInfo(BuildContext context, String title, String body) {
    return showAppBottomSheet<void>(
      context: context,
      title: title,
      showClose: true,
      builder: (ctx) {
        final t = ctx.tokens;
        return Text(
          body,
          style: DallyType.body.copyWith(
            fontSize: 14,
            color: t.textMuted,
            height: 1.6,
          ),
        );
      },
    );
  }

  static const String _privacyText =
      'Dally runs entirely on your device. It requests no network permission, '
      'makes no network calls, and collects no analytics. Your settings, stats '
      'and saved games live only in this app\'s local storage and never leave '
      'your phone.';

  static const String _creditsText =
      'Built with Flutter. Chess rules by dartchess. Type: Space Grotesk and '
      'JetBrains Mono, bundled locally. Designed and made for quiet moments.';
}

class _OfflineCard extends StatelessWidget {
  const _OfflineCard({required this.tokens});

  final DallyTokens tokens;

  @override
  Widget build(BuildContext context) {
    final t = tokens;
    return Container(
      padding: const EdgeInsets.all(Insets.s5),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: Radii.containerBR,
        border: Border.all(color: t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_outline_rounded, size: 16, color: t.accent),
              const Gap.h(Insets.s2 + 2),
              Flexible(
                child: Text(
                  'Offline by design',
                  style: DallyType.bodyStrong.copyWith(
                    fontSize: 14,
                    color: t.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const Gap(Insets.s3),
          Text(
            'Dally runs entirely on your device. No internet, no ads, no tracking — nothing leaves your phone.',
            style: DallyType.body.copyWith(
              fontSize: 14,
              color: t.textMuted,
              height: 1.6,
            ),
          ),
          const Gap(Insets.s3),
          Wrap(
            spacing: Insets.s2,
            runSpacing: Insets.s2,
            children: [
              _Tag(text: 'No network permission', tokens: t),
              _Tag(text: 'No analytics', tokens: t),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.tokens});

  final String text;
  final DallyTokens tokens;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: tokens.surfaceAlt,
          borderRadius: Radii.pillBR,
        ),
        child: Text(
          text,
          style: DallyType.body.copyWith(fontSize: 11, color: tokens.textMuted),
        ),
      );
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.title,
    required this.tokens,
    required this.onTap,
    this.last = false,
  });

  final String title;
  final DallyTokens tokens;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = tokens;
    return Pressable(
      kind: PressKind.row,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            DallyHaptics.tick();
            onTap();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 15),
            decoration: BoxDecoration(
              border: last
                  ? null
                  : Border(bottom: BorderSide(color: t.surfaceAlt)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: DallyType.body.copyWith(
                      fontSize: 15,
                      color: t.textPrimary,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 18, color: t.textFaint),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
