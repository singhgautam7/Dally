import 'package:flutter/material.dart';

import 'motion_level.dart';

/// Integer count whose changed digits roll vertically right-to-left (20 ms
/// stagger) in Expressive, cross-fade in Subtle, and snap cleanly in Off.
/// At rest, renders a single plain tabular-figure [Text] with zero running tickers.
class RollingNumber extends StatefulWidget {
  const RollingNumber(this.value, {super.key, this.style, this.textAlign});

  final int value;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  State<RollingNumber> createState() => _RollingNumberState();
}

class _RollingNumberState extends State<RollingNumber>
    with SingleTickerProviderStateMixin {
  AnimationController? _c;
  String _from = '';
  bool _up = true;

  @override
  void didUpdateWidget(RollingNumber oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value ||
        MotionTokens.levelOf(context) != MotionLevel.expressive) {
      return;
    }
    _from = '${oldWidget.value}';
    _up = widget.value >= oldWidget.value;
    final changed = _changed();
    final total = MotionTokens.digitRoll +
        const Duration(milliseconds: 20) * (changed > 1 ? changed - 1 : 0);
    (_c ??= AnimationController(vsync: this)
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed && mounted) setState(() {});
          }))
        .duration = total;
    _c!.forward(from: 0);
  }

  int _changed() {
    final to = '${widget.value}';
    var n = 0;
    for (var j = 0; j < to.length; j++) {
      final o = j < _from.length ? _from[_from.length - 1 - j] : null;
      if (o != to[to.length - 1 - j]) n++;
    }
    return n;
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  TextStyle _style(BuildContext context) =>
      (widget.style ?? DefaultTextStyle.of(context).style).copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  @override
  Widget build(BuildContext context) {
    final to = '${widget.value}';
    final style = _style(context);
    final level = MotionTokens.levelOf(context);
    if (level == MotionLevel.subtle) {
      return AnimatedSwitcher(
        duration: MotionTokens.fxFast,
        switchInCurve: MotionTokens.curveEffects,
        switchOutCurve: MotionTokens.curveEffects,
        layoutBuilder: (cur, prev) => Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [...prev, ?cur],
        ),
        child: Text(
          to,
          key: ValueKey<String>(to),
          style: style,
          textAlign: widget.textAlign,
        ),
      );
    }
    final c = _c;
    if (level != MotionLevel.expressive || c == null || !c.isAnimating) {
      return Text(to, style: style, textAlign: widget.textAlign);
    }
    final total = MotionTokens.digitRoll.inMilliseconds;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: c,
        builder: (context, _) {
          final ms = c.value * c.duration!.inMilliseconds;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < to.length; i++)
                _digit(
                  i < to.length - _from.length
                      ? null
                      : _from[_from.length - (to.length - i)],
                  to[i],
                  ((ms - 20.0 * (to.length - 1 - i)) / total).clamp(0.0, 1.0),
                  style,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _digit(String? from, String to, double p, TextStyle style) {
    if (from == to || from == null) return Text(to, style: style);
    final t = MotionTokens.curveEffects.transform(p);
    final d = _up ? 1 : -1;
    return ClipRect(
      child: Stack(
        children: [
          FractionalTranslation(
            translation: Offset(0, -d * t),
            child: Text(from, style: style),
          ),
          FractionalTranslation(
            translation: Offset(0, d * (1 - t)),
            child: Text(to, style: style),
          ),
        ],
      ),
    );
  }
}
