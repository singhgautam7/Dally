import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_providers.dart';
import '../../../core/game/game_registry.dart';
import '../../../core/storage/game_session.dart';
import '../../../core/theme/dally_tokens.dart';
import '../../../core/theme/spacing.dart';
import '../../../core/theme/type_scale.dart';
import '../../../core/widgets/dally_empty_state.dart';
import '../../../core/widgets/floating_header.dart';
import 'activity_screen_items.dart';

/// Stats level 2 — activity heatmap + lazy session log grouped cleanly by day.
class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  static const int _pageSize = 30;
  int _shown = _pageSize;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final history = ref.watch(historyRepositoryProvider);
    final registry = ref.watch(gameRegistryProvider);
    final titles = {for (final m in registry) m.id: m.title};
    final days = history.activityByDay();
    final sessions = history.sessions(limit: _shown);
    final hasMore = history.retainedSessionCount > sessions.length;

    final entries = <_ActivityEntry>[];
    String? currentDay;
    for (final s in sessions) {
      if (s.dayKey != currentDay) {
        currentDay = s.dayKey;
        entries.add(_ActivityDayHeader(currentDay));
      }
      entries.add(_ActivitySession(s, titles[s.gameId] ?? s.gameId));
    }

    return FloatingHeaderScaffold(
      title: 'Activity',
      child: sessions.isEmpty
          ? const Padding(
              padding: EdgeInsets.only(top: 58),
              child: DallyEmptyState(
                icon: Icons.calendar_today_outlined,
                title: 'No history yet',
                message: 'Finished games show up here, newest first.',
              ),
            )
          : NotificationListener<ScrollEndNotification>(
              onNotification: (n) {
                if (hasMore &&
                    n.metrics.pixels > n.metrics.maxScrollExtent - 200) {
                  setState(() => _shown += _pageSize);
                }
                return false;
              },
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  const SliverToBoxAdapter(child: SizedBox(height: 66)),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Insets.s4 + 2,
                      ),
                      child: Column(
                        children: [
                          ActivityHeatmap(days: days),
                          const Gap(Insets.s5),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Insets.s4 + 2,
                    ),
                    sliver: SliverList.builder(
                      itemCount: entries.length + (hasMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == entries.length) {
                          return Padding(
                            padding: const EdgeInsets.only(
                              top: Insets.s3,
                              bottom: Insets.s5,
                            ),
                            child: Text(
                              'Loading more…',
                              style: DallyType.body.copyWith(
                                fontSize: 12,
                                color: t.textFaint,
                              ),
                            ),
                          );
                        }
                        return switch (entries[index]) {
                          _ActivityDayHeader(:final dayKey) =>
                            ActivityDayHeader(dayKey: dayKey),
                          _ActivitySession(:final session, :final title) =>
                            ActivitySessionRow(
                              session: session,
                              title: title,
                            ),
                        };
                      },
                    ),
                  ),
                  const SliverToBoxAdapter(child: Gap(Insets.s5)),
                ],
              ),
            ),
    );
  }
}

sealed class _ActivityEntry {}

class _ActivityDayHeader extends _ActivityEntry {
  _ActivityDayHeader(this.dayKey);
  final String dayKey;
}

class _ActivitySession extends _ActivityEntry {
  _ActivitySession(this.session, this.title);
  final GameSession session;
  final String title;
}

/// 18x7 day heatmap whose levels scale to the player's own busiest day.
class ActivityHeatmap extends StatelessWidget {
  const ActivityHeatmap({super.key, required this.days, this.now});

  final Map<String, int> days;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    var peak = 1;
    for (final n in days.values) {
      if (n > peak) peak = n;
    }
    final today = GameSession.startOfDay(now ?? DateTime.now());

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 3.0;
        var weeks = 18;
        var cell = (constraints.maxWidth - gap * (weeks - 1)) / weeks;
        if (cell < 8) {
          weeks = 14;
          cell = (constraints.maxWidth - gap * (weeks - 1)) / weeks;
        }
        final endOfWeek = GameSession.dayBefore(today, today.weekday - 7);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var w = 0; w < weeks; w++)
                  Column(
                    children: [
                      for (var d = 0; d < 7; d++)
                        Padding(
                          padding: EdgeInsets.only(bottom: d == 6 ? 0 : gap),
                          child: _cell(
                            t,
                            cell,
                            _levelFor(endOfWeek, weeks, w, d, peak, today),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
            const Gap(Insets.s3),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'less',
                  style: DallyType.body.copyWith(fontSize: 10, color: t.textFaint),
                ),
                for (var l = 0; l < 4; l++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: _cell(t, 9, l),
                  ),
                Text(
                  'more',
                  style: DallyType.body.copyWith(fontSize: 10, color: t.textFaint),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  int _levelFor(
    DateTime endOfWeek,
    int weeks,
    int w,
    int d,
    int peak,
    DateTime today,
  ) {
    final offset = (weeks - 1 - w) * 7 + (6 - d);
    final day = GameSession.dayBefore(endOfWeek, offset - 7);
    if (day.isAfter(today)) return -1;
    final n = days[GameSession.dayKeyOf(day)] ?? 0;
    if (n == 0) return 0;
    final ratio = n / peak;
    if (ratio > 0.66) return 3;
    if (ratio > 0.33) return 2;
    return 1;
  }

  Widget _cell(DallyTokens t, double size, int level) {
    final color = switch (level) {
      -1 => Colors.transparent,
      0 => t.surfaceAlt,
      1 => t.accent.withValues(alpha: 0.3),
      2 => t.accent.withValues(alpha: 0.62),
      _ => t.accent,
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
