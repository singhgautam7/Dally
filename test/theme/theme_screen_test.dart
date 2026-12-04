import 'package:dally/core/app_providers.dart';
import 'package:dally/core/routing/routes.dart';
import 'package:dally/core/storage/key_value_store.dart';
import 'package:dally/core/storage/settings.dart';
import 'package:dally/core/theme/accents.dart';
import 'package:dally/core/theme/dally_tokens.dart';
import 'package:dally/core/theme/theme_controller.dart';
import 'package:dally/core/theme/type_scale.dart';
import 'package:dally/core/widgets/generic_palette_preview.dart';
import 'package:dally/features/shell/theme_picker/custom_theme_screen.dart';
import 'package:dally/features/shell/theme_picker/theme_picker_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Map<String, Object> inkPrefs = {
  'settings':
      '{"schemaVersion":4,"paletteId":"ink","themeMode":"dark","accentId":"azure","amoled":false,"paletteStyle":"classic"}',
};

void main() {
  Future<ProviderContainer> pumpTheme(
    WidgetTester tester, {
    Map<String, Object> prefs = inkPrefs,
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    final store = await KeyValueStore.open();
    final container = ProviderContainer(
      overrides: [keyValueStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: Routes.theme,
      routes: [
        GoRoute(
          path: Routes.theme,
          builder: (_, _) => const ThemePickerScreen(),
          routes: [
            GoRoute(
              path: Routes.themeCustomPattern,
              builder: (_, _) => const CustomThemeScreen(),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) {
            final palette = ref.watch(paletteProvider);
            return MaterialApp.router(
              routerConfig: router,
              theme: ThemeData(
                useMaterial3: true,
                fontFamily: DallyType.display,
                scaffoldBackgroundColor: palette.bg,
                extensions: [DallyTokens.of(palette)],
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> openCustom(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.text('OR BUILD ONE'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
  }

  group('the theme presets screen', () {
    testWidgets('opens on the shipped default, Blush, with zero PRO badges',
        (tester) async {
      final container = await pumpTheme(tester, prefs: const {});
      final triple = container.read(themeTripleProvider);
      expect(triple.preset?.id, 'blush');
      expect(triple.mode, DallyMode.light);
      expect(triple.accentId, 'blush');
      expect(triple.amoled, isFalse);
      expect(find.text('CURRENT'), findsOneWidget);
      expect(find.text('PRO'), findsNothing);
      expect(find.byIcon(Icons.lock), findsNothing);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      final darkBlush = container.read(themeTripleProvider);
      expect(darkBlush.mode, DallyMode.dark);
      expect(darkBlush.preset?.id, 'blush');
      expect(darkBlush.preset?.name, 'Blush');
    });

    testWidgets('lists expanded presets across Light, Dark and Pure black in grid',
        (tester) async {
      await pumpTheme(tester);
      expect(find.text('Ink'), findsWidgets);
      expect(find.text('Void'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Obsidian'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Obsidian'), findsWidgets);
      expect(find.text('PRO'), findsNothing);
    });

    testWidgets('exposes System / Light / Dark, Expressive colours, and Pure black',
        (tester) async {
      final container = await pumpTheme(tester);
      await tester.tap(find.text('System'));
      await tester.pumpAndSettle();
      expect(
        container.read(themeTripleProvider).modePreference,
        DallyThemeMode.system,
      );

      await tester.tap(find.text('Expressive colours'));
      await tester.pumpAndSettle();
      expect(
        container.read(themeTripleProvider).paletteStyle,
        PaletteStyle.expressive,
      );

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pure black'));
      await tester.pumpAndSettle();
      expect(container.read(themeTripleProvider).amoled, isTrue);
    });

    testWidgets('picking a preset updates theme accent & CURRENT badge while keeping mode',
        (tester) async {
      final container = await pumpTheme(tester);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -280));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Meadow'));
      await tester.pumpAndSettle();

      final triple = container.read(themeTripleProvider);
      expect(triple.mode, DallyMode.dark);
      expect(triple.accentId, 'meadow');
      expect(triple.amoled, isFalse);
      expect(triple.preset?.name, 'Meadow');

      // Every preview card in the grid follows the active mode (Dark here, including Blush).
      final blushCard = tester
          .widgetList<GenericPalettePreview>(find.byType(GenericPalettePreview))
          .firstWhere((c) => c.palette.id == 'blush');
      expect(blushCard.palette.mode, DallyMode.dark);

      // Switching to Light turns all preview cards light (including Ink).
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 280));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      final inkCard = tester
          .widgetList<GenericPalettePreview>(find.byType(GenericPalettePreview))
          .firstWhere((c) => c.palette.id == 'ink');
      expect(inkCard.palette.mode, DallyMode.light);
    });

    testWidgets('a custom triple marks Custom row as current and no preset card',
        (tester) async {
      final container = await pumpTheme(tester);
      await openCustom(tester);
      await tester.tap(find.bySemanticsLabel('Citron'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pure black'));
      await tester.pumpAndSettle();
      expect(container.read(themeTripleProvider).preset, isNull);

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('OR BUILD ONE'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('CURRENT'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

      final cards = tester.widgetList<GenericPalettePreview>(
        find.byType(GenericPalettePreview),
      );
      expect(cards.any((c) => c.selected), isFalse);
    });
  });

  group('the custom theme screen', () {
    testWidgets('names matching presets and custom triples accurately',
        (tester) async {
      final container = await pumpTheme(tester);
      await openCustom(tester);
      expect(find.text('Showing Ink'), findsOneWidget);
      expect(find.text('APPLIES AS YOU TAP · NO SAVE BUTTON'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Citron'));
      await tester.pumpAndSettle();
      expect(container.read(themeTripleProvider).preset, isNull);
      expect(find.text('MATCHES NO PRESET · SHOWN AS CUSTOM'), findsOneWidget);
    });

    testWidgets('Pure black matches Void when Azure + Dark are active, and disables in Light',
        (tester) async {
      final container = await pumpTheme(tester);
      await openCustom(tester);
      await tester.tap(find.text('Pure black'));
      await tester.pumpAndSettle();
      expect(container.read(themeTripleProvider).preset?.name, 'Void');
      expect(find.text('Showing Void'), findsOneWidget);

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(find.text('Dark mode only'), findsOneWidget);
      await tester.tap(find.text('Pure black'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(container.read(paletteProvider).isAmoled, isFalse);
      expect(container.read(paletteProvider).bg, kLightRamp.bg);
    });

    testWidgets('all twenty accents are offered and persist', (tester) async {
      final container = await pumpTheme(tester);
      await openCustom(tester);
      for (final a in kDallyAccents) {
        expect(find.bySemanticsLabel(a.name), findsOneWidget, reason: a.name);
      }
      await tester.tap(find.bySemanticsLabel('Indigo'));
      await tester.pumpAndSettle();
      final store = container.read(keyValueStoreProvider);
      final reopened = ProviderContainer(
        overrides: [keyValueStoreProvider.overrideWithValue(store)],
      );
      addTearDown(reopened.dispose);
      expect(reopened.read(themeTripleProvider).accentId, 'indigo');
    });
  });
}
