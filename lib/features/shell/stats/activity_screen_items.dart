import 'package:flutter/material.dart';

import '../../../core/storage/game_session.dart';
import '../../../core/theme/dally_tokens.dart';
import '../../../core/theme/spacing.dart';
import '../../../core/theme/type_scale.dart';
import '../../../core/util/format.dart';

class ActivityDayHeader extends StatelessWidget {
  const ActivityDayHeader({super.key, required this.dayKey});

  final String dayKey;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final parts = dayKey.split('-').map(int.tryParse).toList();
    final label = parts.length == 3 && !parts.contains(null)
        ? formatDayLabel(DateTime(parts[0]!, parts[1]!, parts[2]!))
        : dayKey;
    return Padding(
      padding: const EdgeInsets.only(top: Insets.s4, bottom: Insets.s2),
      child: Text(
        label.toUpperCase(),
        style: DallyType.label.copyWith(
          fontSize: 10,
          letterSpacing: 1.4,
          color: t.textFaint,
        ),
      ),
    );
  }
}

class ActivitySessionRow extends StatelessWidget {
  const ActivitySessionRow({
    super.key,
    required this.session,
    required this.title,
  });

  final GameSession session;
  final String title;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final left = session.configLabel.isEmpty
        ? formatTimeOfDay(session.startedAt)
        : '${session.configLabel} · ${formatTimeOfDay(session.startedAt)}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: DallyType.bodyStrong.copyWith(
                    fontSize: 14,
                    color: t.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  left,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DallyType.monoSm.copyWith(
                    fontSize: 10,
                    color: t.textFaint,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                session.outcome.label,
                style: DallyType.body.copyWith(fontSize: 12, color: t.textMuted),
              ),
              const SizedBox(height: 2),
              Text(
                formatDurationShort(session.durationSeconds),
                style: DallyType.monoSm.copyWith(
                  fontSize: 10,
                  color: t.textFaint,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
