import 'package:flutter/material.dart';

import '../../core/theme/dally_tokens.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/type_scale.dart';
import '../../core/widgets/shell_header.dart';

/// Fallback screen shown when a game route receives an unknown id or missing
/// config arguments.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Insets.s2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ShellHeader(title: title),
              const Spacer(),
              Center(
                child: Text(
                  'Unavailable — open from the game list.',
                  style: DallyType.body.copyWith(color: t.textFaint),
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
