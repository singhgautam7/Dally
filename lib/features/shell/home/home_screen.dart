import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_providers.dart';
import '../../../core/game/game_category.dart';
import '../../../core/game/game_module.dart';
import '../../../core/game/game_registry.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/dally_tokens.dart';
import '../../../core/theme/spacing.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/theme/type_scale.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon_button.dart';
import '../../../core/widgets/dally_empty_state.dart';
import '../../../core/widgets/filter_chip_pill.dart';
import '../../../core/widgets/floating_header.dart';
import '../../../core/widgets/game_tile.dart';
import 'filter_sheet.dart';
import 'home_filter.dart';
import 'search_field.dart';

/// Home = the games list. Registry-driven, grouped into labelled sections.
/// Floating header floats ONLY the top bar (`Dally` + search/stats/settings/theme
/// plain icon buttons); filter chips scroll naturally with the game list.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _searching = false;

  void _enterSearch() => setState(() => _searching = true);

  void _exitSearch() {
    ref.read(searchQueryProvider.notifier).clear();
    setState(() => _searching = false);
  }

  void _open(GameModule m) => context.push(Routes.gameSetup(m.id));

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final filter = ref.watch(homeFilterProvider);
    final sections = ref.watch(homeSectionsProvider);
    final categories = ref.watch(availableCategoriesProvider);
    final total = ref.watch(gameCountProvider);
    final matching = ref.watch(filteredGamesProvider).length;
    final accent = ref.watch(paletteProvider).accent;

    final Widget headerBar = _searching
        ? SearchBarRow(onCancel: _exitSearch)
        : Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: Insets.s2),
                  child: Text(
                    'Dally',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DallyType.displayLg.copyWith(color: t.textPrimary),
                  ),
                ),
              ),
              AppIconButton(
                icon: Icons.search_rounded,
                semanticLabel: 'Search games',
                kind: AppIconButtonKind.plain,
                onPressed: _enterSearch,
              ),
              AppIconButton(
                icon: Icons.bar_chart_rounded,
                semanticLabel: 'Stats',
                kind: AppIconButtonKind.plain,
                onPressed: () => context.push(Routes.stats),
              ),
              AppIconButton(
                icon: Icons.tune_rounded,
                semanticLabel: 'Settings',
                kind: AppIconButtonKind.plain,
                onPressed: () => context.push(Routes.settings),
              ),
              AppIconButton(
                icon: null,
                semanticLabel: 'Change theme',
                kind: AppIconButtonKind.plain,
                onPressed: () => context.push(Routes.theme),
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: t.border),
                  ),
                  child: Center(
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );

    return FloatingHeaderScaffold(
      showBack: false,
      pinHeader: _searching,
      headerHeight: 58,
      headerChild: Padding(
        padding: const EdgeInsets.only(left: Insets.s2),
        child: headerBar,
      ),
      child: _searching
          ? Padding(
              padding: const EdgeInsets.fromLTRB(
                Insets.s4 + 2,
                64,
                Insets.s4 + 2,
                0,
              ),
              child: SearchResults(onOpen: _open),
            )
          : _HomeBody(
              categories: categories,
              filter: filter,
              sections: sections,
              total: total,
              matching: matching,
              onOpen: _open,
              onOpenFilterSheet: () => showFilterSheet(context, ref),
              onSelectCategory: (c) =>
                  ref.read(homeFilterProvider.notifier).selectCategory(c),
              onClearFilter: () =>
                  ref.read(homeFilterProvider.notifier).clear(),
            ),
    );
  }
}

class _HomeBody extends ConsumerWidget {
  const _HomeBody({
    required this.categories,
    required this.filter,
    required this.sections,
    required this.total,
    required this.matching,
    required this.onOpen,
    required this.onOpenFilterSheet,
    required this.onSelectCategory,
    required this.onClearFilter,
  });

  final List<GameCategory> categories;
  final HomeFilterState filter;
  final List<(HomeSection, List<GameModule>)> sections;
  final int total;
  final int matching;
  final void Function(GameModule) onOpen;
  final VoidCallback onOpenFilterSheet;
  final void Function(GameCategory?) onSelectCategory;
  final VoidCallback onClearFilter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final stats = ref.watch(statsRepositoryProvider);
    final width = MediaQuery.sizeOf(context).width;
    final cols = width >= 840 ? 4 : (width >= 580 ? 3 : 2);
    final labelled = sections.length > 1;
    final secondary = filter.sheetCount;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Insets.s4 + 2),
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          const SliverToBoxAdapter(child: SizedBox(height: 62)),
          // Filter chip strip lives inside the scrollable list so it scrolls
          // away naturally instead of sticking under the floating header pill.
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: Insets.s3),
              child: SizedBox(
                height: math.max(
                  38.0,
                  MediaQuery.textScalerOf(context).scale(38).clamp(38.0, 62.0),
                ),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  children: [
                    FilterChipPill(
                      label: 'All',
                      selected: filter.isEmpty,
                      onTap: onClearFilter,
                    ),
                    const Gap.h(Insets.s2),
                    for (final c in categories) ...[
                      FilterChipPill(
                        label: c.label,
                        selected: filter.category == c,
                        onTap: () =>
                            onSelectCategory(filter.category == c ? null : c),
                      ),
                      const Gap.h(Insets.s2),
                    ],
                    FilterChipPill(
                      label: secondary == 0 ? 'More' : 'More ($secondary)',
                      selected: secondary > 0,
                      onTap: onOpenFilterSheet,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!filter.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: Insets.s2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$matching of $total game${total == 1 ? '' : 's'}',
                        style: DallyType.monoSm.copyWith(
                          fontSize: 11,
                          color: t.textFaint,
                        ),
                      ),
                    ),
                    AppButton(
                      label: 'Clear',
                      kind: AppButtonKind.text,
                      fullWidth: false,
                      compact: true,
                      onPressed: onClearFilter,
                    ),
                  ],
                ),
              ),
            ),
          if (sections.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: DallyEmptyState(
                icon: Icons.filter_list_off_rounded,
                title: 'No games match',
                message: 'None of the games fit all of those filters together.',
                actionLabel: 'Clear filters',
                onAction: onClearFilter,
              ),
            )
          else
            for (final (section, games) in sections) ...[
              if (labelled)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: section == sections.first.$1 ? Insets.s1 : Insets.s5,
                      bottom: Insets.s3,
                    ),
                    child: Text(
                      section.label.toUpperCase(),
                      style: DallyType.label.copyWith(
                        fontSize: 10,
                        letterSpacing: 1.4,
                        color: t.textFaint,
                      ),
                    ),
                  ),
                ),
              SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: Insets.s3,
                  crossAxisSpacing: Insets.s3,
                  mainAxisExtent: 132,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) {
                    final m = games[i];
                    return RepaintBoundary(
                      child: GameTile(
                        title: m.title,
                        glyphAsset: m.id,
                        vibe: m.vibeLabel,
                        seats: m.players.contains(PlayerMode.passAndPlay)
                            ? m.playerCount
                            : null,
                        best: m.homeBestLabel(stats),
                        bestIsRecord: m.hasSessionOutcome,
                        onTap: () => onOpen(m),
                      ),
                    );
                  },
                  childCount: games.length,
                ),
              ),
            ],
          const SliverToBoxAdapter(child: Gap(Insets.s6)),
        ],
      ),
    );
  }
}
