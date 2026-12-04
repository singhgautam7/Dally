import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/shell/about/about_screen.dart';
import '../../features/shell/coming_soon_screen.dart';
import '../../features/shell/home/home_screen.dart';
import '../../features/shell/settings/settings_screen.dart';
import '../../features/shell/stats/activity_screen.dart';
import '../../features/shell/stats/game_stats_screen.dart';
import '../../features/shell/stats/stats_screen.dart';
import '../../features/shell/theme_picker/custom_theme_screen.dart';
import '../../features/shell/theme_picker/theme_picker_screen.dart';
import '../../features/shell/welcome/welcome_screen.dart';
import '../app_providers.dart';
import '../game/game_registry.dart';
import '../motion/route_styles.dart';
import 'routes.dart';

/// App router driving first-launch Welcome, Home, pushed utility screens,
/// and registry-resolved game setup/play routes with motion-level transitions.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: Routes.home,
    redirect: (context, state) {
      final seen = ref.read(welcomeSeenProvider);
      final atWelcome = state.matchedLocation == Routes.welcome;
      if (!seen && !atWelcome) return Routes.welcome;
      if (seen && atWelcome) return Routes.home;
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.welcome,
        pageBuilder: (context, state) => motionPage(
          key: state.pageKey,
          context: context,
          child: const WelcomeScreen(),
        ),
      ),
      GoRoute(
        path: Routes.home,
        pageBuilder: (context, state) => motionPage(
          key: state.pageKey,
          context: context,
          child: const HomeScreen(),
        ),
      ),
      GoRoute(
        path: Routes.stats,
        pageBuilder: (context, state) => motionPage(
          key: state.pageKey,
          context: context,
          child: const StatsScreen(),
        ),
        routes: [
          GoRoute(
            path: 'activity',
            pageBuilder: (context, state) => motionPage(
              key: state.pageKey,
              context: context,
              child: const ActivityScreen(),
            ),
          ),
          GoRoute(
            path: Routes.statsGamePattern,
            pageBuilder: (context, state) => motionPage(
              key: state.pageKey,
              context: context,
              child: GameStatsScreen(gameId: state.pathParameters['id']!),
            ),
          ),
        ],
      ),
      GoRoute(
        path: Routes.settings,
        pageBuilder: (context, state) => motionPage(
          key: state.pageKey,
          context: context,
          child: const SettingsScreen(),
        ),
      ),
      GoRoute(
        path: Routes.about,
        pageBuilder: (context, state) => motionPage(
          key: state.pageKey,
          context: context,
          child: const AboutScreen(),
        ),
      ),
      GoRoute(
        path: Routes.theme,
        pageBuilder: (context, state) => motionPage(
          key: state.pageKey,
          context: context,
          child: const ThemePickerScreen(),
        ),
        routes: [
          GoRoute(
            path: Routes.themeCustomPattern,
            pageBuilder: (context, state) => motionPage(
              key: state.pageKey,
              context: context,
              child: const CustomThemeScreen(),
            ),
          ),
        ],
      ),
      GoRoute(
        path: Routes.gameSetupPattern,
        pageBuilder: (context, state) {
          final id = state.pathParameters['id']!;
          final module = ref.read(gameByIdProvider(id));
          final Widget screen = module == null
              ? const ComingSoonScreen(title: 'Game')
              : _RegistryScreen(
                  builder: (c, r) => module.buildSetupScreen(c, r),
                );
          return motionPage(
            key: state.pageKey,
            context: context,
            child: screen,
          );
        },
        routes: [
          GoRoute(
            path: 'play',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id']!;
              final module = ref.read(gameByIdProvider(id));
              final config = state.extra;
              final Widget screen = (module == null || config == null)
                  ? const ComingSoonScreen(title: 'Game')
                  : _RegistryScreen(
                      builder: (c, r) =>
                          module.buildPlayScreen(c, r, config as dynamic),
                    );
              return motionPage(
                key: state.pageKey,
                context: context,
                child: screen,
              );
            },
          ),
        ],
      ),
    ],
  );
});

class _RegistryScreen extends ConsumerWidget {
  const _RegistryScreen({required this.builder});

  final Widget Function(BuildContext context, WidgetRef ref) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) => builder(context, ref);
}
