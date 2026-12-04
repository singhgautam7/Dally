import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../motion/motion_level.dart';
import '../theme/dally_tokens.dart';
import '../theme/spacing.dart';
import '../theme/theme_controller.dart';
import '../theme/type_scale.dart';
import 'app_icon_button.dart';

/// Shared page scaffold implementing the Kuber / Mull floating pill header:
/// - At the top of scroll (`offset <= 6`): docked flat header on `t.bg`.
/// - Scrolled down: morphs into a floating pill (`t.surface`, hairline border,
///   elevation) governed by [floatingHeaderModeProvider] (`always`, `scrollUp`,
///   `scrollStop`, `off`).
/// - All icon actions default to Dally's clean plain style (no circular disc).
class FloatingHeaderScaffold extends ConsumerStatefulWidget {
  const FloatingHeaderScaffold({
    super.key,
    this.title,
    this.showBack = true,
    this.onBack,
    this.trailing = const [],
    this.headerChild,
    this.headerHeight = 58,
    this.floatingHorizontalMargin = Insets.s4,
    this.backgroundColor,
    this.pinHeader = false,
    required this.child,
  });

  final String? title;
  final bool showBack;
  final VoidCallback? onBack;
  final List<Widget> trailing;

  /// Optional custom content replacing default back+title+trailing inside the
  /// top bar (e.g. HomeScreen switching between `'Dally'` and search input).
  final Widget? headerChild;
  final double headerHeight;
  final double floatingHorizontalMargin;
  final Color? backgroundColor;
  final bool pinHeader;

  /// Scrollable page body. Must have a vertical [Scrollable] if scroll-linked
  /// pill transitions are expected; add top padding of [headerHeight] inside its
  /// scroll list (or use [FloatingHeaderScaffold.topSpacer]).
  final Widget child;

  static SizedBox topSpacer({double height = 58}) => SizedBox(height: height);

  @override
  ConsumerState<FloatingHeaderScaffold> createState() =>
      _FloatingHeaderScaffoldState();
}

class _FloatingHeaderScaffoldState
    extends ConsumerState<FloatingHeaderScaffold> {
  bool _atTop = true;
  bool _scrollingUp = false;
  bool _scrolling = false;
  double _lastOffset = 0;
  Timer? _stopTimer;

  @override
  void dispose() {
    _stopTimer?.cancel();
    super.dispose();
  }

  void _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical || n.depth != 0) return;
    final px = n.metrics.pixels;
    final atTop = px <= 6;

    if (n is ScrollStartNotification) {
      _stopTimer?.cancel();
      if (!_scrolling || _atTop != atTop) {
        setState(() {
          _scrolling = true;
          _atTop = atTop;
        });
      }
    } else if (n is ScrollUpdateNotification) {
      final delta = px - _lastOffset;
      _lastOffset = px;
      var nextUp = _scrollingUp;
      if (delta < -2) nextUp = true;
      if (delta > 2) nextUp = false;
      _stopTimer?.cancel();
      _stopTimer = Timer(const Duration(milliseconds: 180), () {
        if (mounted && _scrolling) setState(() => _scrolling = false);
      });
      if (_atTop != atTop || _scrollingUp != nextUp || !_scrolling) {
        setState(() {
          _atTop = atTop;
          _scrollingUp = nextUp;
          _scrolling = true;
        });
      }
    } else if (n is ScrollEndNotification) {
      _stopTimer?.cancel();
      _stopTimer = Timer(const Duration(milliseconds: 140), () {
        if (mounted && _scrolling) setState(() => _scrolling = false);
      });
      if (_atTop != atTop) setState(() => _atTop = atTop);
    }
  }

  bool _visible(FloatingHeaderMode mode) {
    if (widget.pinHeader || _atTop) return true;
    return switch (mode) {
      FloatingHeaderMode.always => true,
      FloatingHeaderMode.scrollUp => _scrollingUp,
      FloatingHeaderMode.scrollStop => !_scrolling,
      FloatingHeaderMode.off => false,
    };
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final mode = ref.watch(floatingHeaderModeProvider);
    final level = MotionTokens.levelOf(context);
    final viewPad = MediaQuery.paddingOf(context);
    final safeTop = viewPad.top;
    final shown = _visible(mode);
    final pill = (!_atTop && mode != FloatingHeaderMode.off) || widget.pinHeader;
    final barHeight = math.max(
      widget.headerHeight,
      MediaQuery.textScalerOf(context).scale(widget.headerHeight),
    );

    final dur = switch (level) {
      MotionLevel.expressive => MotionTokens.defaultCurve.settle,
      MotionLevel.subtle => MotionTokens.subtleCurve.settle,
      MotionLevel.off => Duration.zero,
    };
    final curve = level == MotionLevel.expressive
        ? MotionTokens.defaultCurve.clamped
        : MotionTokens.subtleCurve.clamped;

    final hPad = pill ? widget.floatingHorizontalMargin : 0.0;
    final topPad = safeTop + (pill ? 6.0 : 0.0);

    final Widget headerContent = widget.headerChild ??
        Row(
          children: [
            if (widget.showBack)
              AppIconButton(
                icon: Icons.chevron_left_rounded,
                semanticLabel: 'Back',
                kind: AppIconButtonKind.plain,
                glyphSize: 26,
                onPressed:
                    widget.onBack ?? () => Navigator.of(context).maybePop(),
              )
            else
              const Gap.h(Insets.s4),
            if (widget.title != null)
              Expanded(
                child: Text(
                  widget.title!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DallyType.title.copyWith(color: t.textPrimary),
                ),
              )
            else
              const Spacer(),
            ...widget.trailing,
            if (widget.trailing.isEmpty) const Gap.h(Insets.s2),
          ],
        );

    final Widget pillBar = AnimatedContainer(
      duration: dur,
      curve: curve,
      height: barHeight,
      margin: EdgeInsets.symmetric(horizontal: hPad),
      padding: EdgeInsets.symmetric(
        horizontal: pill ? Insets.s2 : (widget.showBack ? Insets.s1 : Insets.s2),
      ),
      decoration: BoxDecoration(
        color: pill ? t.surface : (widget.backgroundColor ?? t.bg),
        borderRadius: BorderRadius.circular(pill ? 28 : 0),
        border: pill ? Border.all(color: t.border) : null,
        boxShadow: pill
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: t.bg.computeLuminance() < 0.2 ? 0.36 : 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: headerContent,
    );

    final hideOffset = -(safeTop + barHeight + 24);

    return Scaffold(
      backgroundColor: widget.backgroundColor ?? t.bg,
      body: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          _onScroll(n);
          return false;
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: SafeArea(
                top: true,
                bottom: false,
                child: widget.child,
              ),
            ),
            AnimatedPositioned(
              duration: dur,
              curve: curve,
              top: shown ? topPad : hideOffset,
              left: viewPad.left,
              right: viewPad.right,
              child: IgnorePointer(
                ignoring: !shown,
                child: AnimatedOpacity(
                  duration: dur,
                  curve: MotionTokens.curveEffects,
                  opacity: shown ? 1 : 0,
                  child: pillBar,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
