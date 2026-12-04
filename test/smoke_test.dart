import 'package:dally/app.dart';
import 'package:dally/core/app_providers.dart';
import 'package:dally/core/storage/key_value_store.dart';
import 'package:dally/core/theme/dally_tokens.dart';
import 'package:dally/core/theme/palettes.dart';
import 'package:dally/features/shell/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('app boots into the welcome flow on first launch', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await KeyValueStore.open();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [keyValueStoreProvider.overrideWithValue(store)],
        child: const DallyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dally'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Back'), findsNothing);
    expect(
      find.text('100% offline · no ads · no tracking · no accounts'),
      findsOneWidget,
    );
  });

  testWidgets('welcome -> theme step -> Home shows the registry grid',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await KeyValueStore.open();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [keyValueStoreProvider.overrideWithValue(store)],
        child: const DallyApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Advance from Intro (Next only) to Pick a look (Back + Get started) -> Home.
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Pick a look'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text('2048'), findsOneWidget);
    expect(find.text('Minesweeper'), findsOneWidget);
  });

  testWidgets('Settings omits On-screen controls and right-aligns row values',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await KeyValueStore.open();
    final palette = DallyPalettes.ofPreset(DallyPalettes.fallback);
    final router = GoRouter(
      initialLocation: '/settings',
      routes: [
        GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [keyValueStoreProvider.overrideWithValue(store)],
        child: MaterialApp.router(
          routerConfig: router,
          theme: ThemeData(
            useMaterial3: true,
            extensions: [DallyTokens.of(palette)],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('On-screen controls'), findsNothing);
    final alwaysBox = tester.getRect(find.text('Always'));
    final aboutChevron = tester.getRect(find.byIcon(Icons.chevron_right_rounded).last);
    // Floating header value sits right next to the trailing chevron (< 28dp gap),
    // not stranded near the middle of the row.
    expect((aboutChevron.left - alwaysBox.right).abs(), lessThan(28.0));
  });
}
