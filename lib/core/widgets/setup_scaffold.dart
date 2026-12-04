import 'package:flutter/material.dart';

import '../theme/dally_tokens.dart';
import '../theme/spacing.dart';
import '../theme/type_scale.dart';
import 'app_button.dart';
import 'primary_pill.dart';
import 'shell_header.dart';

/// Labeled section inside a game setup screen.
class SetupSection extends StatelessWidget {
  const SetupSection({
    super.key,
    required this.label,
    required this.child,
    this.caption,
  });

  final String label;
  final Widget child;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label.toUpperCase(),
          style: DallyType.label.copyWith(
            color: t.textMuted,
            letterSpacing: 1.0,
          ),
        ),
        const Gap(Insets.s3),
        child,
        if (caption != null) ...[
          const Gap(Insets.s1),
          Text(
            caption!,
            style: DallyType.label.copyWith(color: t.textFaint, fontSize: 12),
          ),
        ],
      ],
    );
  }
}

/// Shared layout skeleton for every game's pre-match setup screen.
class SetupScaffold extends StatelessWidget {
  const SetupScaffold({
    super.key,
    required this.title,
    this.preview,
    required this.options,
    this.onHowToPlay,
    this.bestLine,
    this.continueLabel,
    this.onContinue,
    required this.startLabel,
    required this.onStart,
    this.startEnabled = true,
  });

  final String title;
  final Widget? preview;
  final List<Widget> options;
  final VoidCallback? onHowToPlay;
  final String? bestLine;
  final String? continueLabel;
  final VoidCallback? onContinue;
  final String startLabel;
  final VoidCallback onStart;
  final bool startEnabled;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final resume = continueLabel != null && onContinue != null;
    final effectiveStart = startEnabled ? onStart : null;

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Insets.s4 + 2,
            Insets.s2,
            Insets.s4 + 2,
            Insets.s5,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ShellHeader(title: title),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (preview != null) ...[
                        const Gap(Insets.s6),
                        Center(child: preview),
                      ],
                      const Gap(Insets.s6),
                      for (var i = 0; i < options.length; i++) ...[
                        if (i > 0) const Gap(Insets.s5),
                        options[i],
                      ],
                      const Gap(Insets.s5),
                    ],
                  ),
                ),
              ),
              if (bestLine != null) ...[
                Text(
                  bestLine!,
                  textAlign: TextAlign.center,
                  style: DallyType.label.copyWith(color: t.textFaint, fontSize: 12),
                ),
                const Gap(Insets.s4),
              ],
              if (resume) ...[
                PrimaryPill(label: continueLabel!, onPressed: onContinue),
                const Gap(Insets.s3),
              ],
              if (onHowToPlay != null) ...[
                Row(
                  children: [
                    Expanded(child: HowToPlayLink(onTap: onHowToPlay!)),
                    const Gap.h(Insets.s2 + 2),
                    Expanded(
                      child: resume
                          ? PrimaryPill.secondary(
                              label: startLabel,
                              onPressed: effectiveStart,
                              enabled: startEnabled,
                            )
                          : PrimaryPill(
                              label: startLabel,
                              onPressed: effectiveStart,
                              enabled: startEnabled,
                            ),
                    ),
                  ],
                ),
              ] else if (resume)
                PrimaryPill.secondary(
                  label: startLabel,
                  onPressed: effectiveStart,
                  enabled: startEnabled,
                )
              else
                PrimaryPill(
                  label: startLabel,
                  onPressed: effectiveStart,
                  enabled: startEnabled,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Secondary action button opening a game's How-to-play sheet.
class HowToPlayLink extends StatelessWidget {
  const HowToPlayLink({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppButton(
        label: 'How to play',
        kind: AppButtonKind.outline,
        onPressed: onTap,
      );
}
