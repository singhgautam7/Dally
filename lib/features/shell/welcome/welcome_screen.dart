import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_providers.dart';
import '../../../core/motion/motion.dart';
import '../../../core/routing/routes.dart';
import '../../../core/storage/settings.dart';
import '../../../core/theme/dally_tokens.dart';
import '../../../core/theme/palettes.dart';
import '../../../core/theme/spacing.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/theme/type_scale.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/game_glyph.dart';
import '../../../core/widgets/generic_palette_preview.dart';
import '../../../core/widgets/segmented_toggle.dart';

/// Two-page first-launch onboarding built on Kuber / Mull's PageView +
/// scroll-safe fit guard, creative offline SVG glyph animations, and instant
/// Theme setup with [ThemeRipple].
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pages = PageController();
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  int _page = 0;

  static const int _pageCount = 2;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final off = MotionTokens.levelOf(context) == MotionLevel.off;
    if (off) {
      _ambient.stop();
      _ambient.value = 1;
    } else if (_ambient.value == 0 && !_ambient.isAnimating) {
      _ambient.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    _ambient.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(welcomeSeenProvider.notifier).markSeen();
    if (mounted) context.go(Routes.home);
  }

  void _next() {
    if (_page < _pageCount - 1) {
      final level = MotionTokens.levelOf(context);
      if (level == MotionLevel.off) {
        _pages.jumpToPage(_page + 1);
      } else {
        _pages.animateToPage(
          _page + 1,
          duration: MotionTokens.defaultCurve.settle,
          curve: MotionTokens.defaultCurve.clamped,
        );
      }
    } else {
      _finish();
    }
  }

  void _back() {
    if (_page <= 0) return;
    final level = MotionTokens.levelOf(context);
    if (level == MotionLevel.off) {
      _pages.jumpToPage(_page - 1);
    } else {
      _pages.animateToPage(
        _page - 1,
        duration: MotionTokens.defaultCurve.settle,
        curve: MotionTokens.defaultCurve.clamped,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final level = MotionTokens.levelOf(context);
    final isLast = _page == _pageCount - 1;
    final showBack = _page > 0;
    final resizeDur = level == MotionLevel.off
        ? Duration.zero
        : MotionTokens.defaultCurve.settle;
    final resizeCurve = level == MotionLevel.expressive
        ? MotionTokens.defaultCurve.clamped
        : MotionTokens.subtleCurve.clamped;

    return PopScope(
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: t.bg,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top bar: page indicator dots + Skip on page 0
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Insets.s4,
                  Insets.s2,
                  Insets.s3,
                  Insets.s1,
                ),
                child: Row(
                  children: [
                    const Gap.h(Insets.s2),
                    _PageDots(count: _pageCount, current: _page, level: level),
                    const Spacer(),
                    if (!isLast)
                      AppButton(
                        label: 'Skip',
                        kind: AppButtonKind.text,
                        fullWidth: false,
                        compact: true,
                        onPressed: _finish,
                      )
                    else
                      const SizedBox(height: 44),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  physics: const BouncingScrollPhysics(),
                  onPageChanged: (i) {
                    setState(() => _page = i);
                    if (MotionTokens.levelOf(context) != MotionLevel.off) {
                      _ambient.forward(from: 0);
                    }
                  },
                  children: [
                    _IntroPage(ambient: _ambient, level: level),
                    const _ThemeSetupPage(),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Insets.s5,
                  Insets.s2,
                  Insets.s5,
                  Insets.s4,
                ),
                child: Row(
                  children: [
                    AnimatedSize(
                      duration: resizeDur,
                      curve: resizeCurve,
                      alignment: Alignment.centerLeft,
                      child: showBack
                          ? Padding(
                              padding: const EdgeInsets.only(right: Insets.s3),
                              child: SizedBox(
                                width: 116,
                                height: 48,
                                child: AppButton(
                                  label: 'Back',
                                  kind: AppButtonKind.outline,
                                  onPressed: _back,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    Expanded(
                      child: AppButton(
                        label: isLast ? 'Get started' : 'Next',
                        onPressed: _next,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({
    required this.count,
    required this.current,
    required this.level,
  });

  final int count;
  final int current;
  final MotionLevel level;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final dur = level == MotionLevel.off
        ? Duration.zero
        : MotionTokens.fxDefault;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const Gap.h(6),
          AnimatedContainer(
            duration: dur,
            curve: MotionTokens.curveEffects,
            width: i == current ? 22 : 7,
            height: 7,
            decoration: BoxDecoration(
              color: i == current ? t.accent : t.border,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ],
      ],
    );
  }
}

/// Scroll-safe container that stays pinned gracefully at large accessibility
/// font scales with a soft bottom fade when scrolling is needed.
class _OnboardingFit extends StatelessWidget {
  const _OnboardingFit({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        children: [
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              Insets.s5,
              Insets.s3,
              Insets.s5,
              Insets.s4,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: math.max(0.0, constraints.maxWidth - Insets.s5 * 2),
                minHeight: math.max(0.0, constraints.maxHeight - Insets.s5),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: child,
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 18,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [t.bg.withValues(alpha: 0), t.bg],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IntroPage extends StatelessWidget {
  const _IntroPage({required this.ambient, required this.level});

  final AnimationController ambient;
  final MotionLevel level;

  static const _orbitGlyphs = [
    ('game_2048', -0.95, -0.55),
    ('chess', 0.92, -0.62),
    ('minesweeper', -1.05, 0.35),
    ('snake', 1.02, 0.28),
    ('sudoku', -0.45, 0.88),
    ('double_pendulum', 0.50, 0.84),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final animate = level != MotionLevel.off;

    return _OnboardingFit(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: 210,
            width: 260,
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: ambient,
                builder: (context, _) {
                  final phase = animate ? ambient.value * 2 * math.pi : 0.0;
                  final amp = level == MotionLevel.expressive ? 7.0 : 3.0;
                  return GestureDetector(
                    onTap: animate ? () => ambient.forward(from: 0) : null,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color.lerp(t.surfaceAlt, t.accent, 0.14),
                            border: Border.all(color: t.border),
                          ),
                          child: Center(
                            child: Text(
                              'D',
                              style: DallyType.displayLg.copyWith(
                                fontSize: 46,
                                color: t.accent,
                              ),
                            ),
                          ),
                        ),
                        for (var i = 0; i < _orbitGlyphs.length; i++)
                          Transform.translate(
                            offset: Offset(
                              _orbitGlyphs[i].$2 * 96,
                              _orbitGlyphs[i].$3 * 72 +
                                  (animate
                                      ? math.sin(phase + i * 1.1) * amp
                                      : 0),
                            ),
                            child: Transform.rotate(
                              angle: animate
                                  ? math.sin(phase + i * 0.9) *
                                      (level == MotionLevel.expressive ? 0.09 : 0.03)
                                  : 0,
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: t.surface,
                                  borderRadius: Radii.cellBR,
                                  border: Border.all(color: t.border),
                                ),
                                child: GameGlyph(
                                  asset: _orbitGlyphs[i].$1,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          const Gap(Insets.s5),
          Text(
            'Dally',
            style: DallyType.displayLg.copyWith(
              fontSize: 40,
              color: t.textPrimary,
            ),
          ),
          const Gap(Insets.s3),
          Text(
            'A quiet shelf of offline games, brain drills and physics toys.',
            textAlign: TextAlign.center,
            style: DallyType.body.copyWith(
              fontSize: 16,
              height: 1.45,
              color: t.textMuted,
            ),
          ),
          const Gap(Insets.s5),
          Text(
            '100% offline · no ads · no tracking · no accounts',
            textAlign: TextAlign.center,
            style: DallyType.monoSm.copyWith(
              fontSize: 11,
              color: t.textFaint,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeSetupPage extends ConsumerWidget {
  const _ThemeSetupPage();

  static const _featuredIds = [
    'blush',
    'ink',
    'meadow',
    'ember',
    'sage',
    'indigo',
    'tide',
    'rose',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final triple = ref.watch(themeTripleProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    final featured = [
      for (final id in _featuredIds)
        DallyPalettes.presetById(id) ?? DallyPalettes.fallback,
    ];

    return _OnboardingFit(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Pick a look',
            style: DallyType.title.copyWith(
              fontSize: 28,
              color: t.textPrimary,
            ),
          ),
          const Gap(Insets.s2),
          Text(
            'Follow your phone or pick any palette now — switch anytime from Home.',
            style: DallyType.body.copyWith(
              fontSize: 14,
              height: 1.45,
              color: t.textMuted,
            ),
          ),
          const Gap(Insets.s4),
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
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: Insets.s3,
              crossAxisSpacing: Insets.s3,
              childAspectRatio: 1.0,
            ),
            itemCount: featured.length,
            itemBuilder: (context, i) {
              final preset = featured[i];
              final palette = DallyPalettes.build(
                mode: triple.mode,
                accentId: preset.accentId,
                amoled: triple.amoledActive,
                tint: preset.tint,
                id: preset.id,
                name: preset.name,
                style: triple.paletteStyle,
                highContrastText: triple.highContrastText,
              );
              final selected = triple.preset?.id == preset.id;
              return Builder(
                builder: (cardCtx) => Pressable(
                  kind: PressKind.card,
                  onTap: () {
                    DallyHaptics.tick();
                    ThemeRipple.run(
                      cardCtx,
                      () => controller.selectPreset(preset, preserveMode: true),
                    );
                  },
                  child: GenericPalettePreview(
                    palette: palette,
                    selected: selected,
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
