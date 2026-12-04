import 'package:dally/core/theme/dally_tokens.dart';
import 'package:dally/core/theme/palettes.dart';
import 'package:dally/core/theme/spacing.dart';
import 'package:dally/core/theme/type_scale.dart';
import 'package:dally/core/widgets/app_icon_button.dart';
import 'package:dally/core/widgets/primary_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Undo and Overflow share Dally's clean plain-icon-button chrome (no circular
/// background fill) with >= 48 dp touch targets, tooltips, and semantics.
void main() {
  Future<void> pump(WidgetTester tester, Widget child) async {
    final palette = DallyPalettes.byId('ink');
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: DallyType.display,
        extensions: [DallyTokens.of(palette)],
      ),
      home: Scaffold(body: Center(child: child)),
    ));
  }

  group('the chrome pair share one clean icon-button shape', () {
    testWidgets('both are built from ChromeButton -> plain AppIconButton',
        (tester) async {
      await pump(
        tester,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            UndoButton(onTap: () {}, enabled: true),
            OverflowButton(onTap: () {}),
          ],
        ),
      );
      expect(find.byType(ChromeButton), findsNWidgets(2));
      expect(find.byType(AppIconButton), findsNWidgets(2));
      for (final btn in tester.widgetList<AppIconButton>(find.byType(AppIconButton))) {
        expect(btn.kind, AppIconButtonKind.plain);
      }
    });

    testWidgets('both meet >= 48 dp touch target and match size', (tester) async {
      await pump(
        tester,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            UndoButton(onTap: () {}, enabled: true),
            OverflowButton(onTap: () {}),
          ],
        ),
      );
      final undoSize = tester.getSize(find.byType(UndoButton));
      final overflowSize = tester.getSize(find.byType(OverflowButton));
      expect(undoSize.width, greaterThanOrEqualTo(48));
      expect(undoSize.height, greaterThanOrEqualTo(48));
      expect(undoSize, overflowSize);
    });

    testWidgets('they do not touch when separated by s2', (tester) async {
      await pump(
        tester,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            UndoButton(onTap: () {}, enabled: true),
            const Gap.h(Insets.s2),
            OverflowButton(onTap: () {}),
          ],
        ),
      );
      final undoRight = tester.getRect(find.byType(UndoButton)).right;
      final overflowLeft = tester.getRect(find.byType(OverflowButton)).left;
      expect(overflowLeft - undoRight, Insets.s2);
    });
  });

  group('states', () {
    testWidgets('a disabled control is dimmed, still there, and inert',
        (tester) async {
      var taps = 0;
      await pump(tester, UndoButton(onTap: () => taps++, enabled: false));

      expect(find.byType(UndoButton), findsOneWidget, reason: 'never hidden');
      final opacity = tester.widget<Opacity>(
        find.descendant(
          of: find.byType(UndoButton),
          matching: find.byType(Opacity),
        ),
      );
      expect(opacity.opacity, lessThan(1));

      await tester.tap(find.byType(UndoButton), warnIfMissed: false);
      await tester.pump();
      expect(taps, 0);
    });

    testWidgets('an enabled control fires once per tap', (tester) async {
      var taps = 0;
      await pump(tester, UndoButton(onTap: () => taps++, enabled: true));
      await tester.tap(find.byType(UndoButton));
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('both carry their own semantics label', (tester) async {
      await pump(
        tester,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            UndoButton(onTap: () {}, enabled: true),
            OverflowButton(onTap: () {}, semanticLabel: 'Pause'),
          ],
        ),
      );
      expect(find.bySemanticsLabel('Undo'), findsOneWidget);
      expect(find.bySemanticsLabel('Pause'), findsOneWidget);
    });
  });

  group('the long-press tooltip', () {
    Future<void> longPress(WidgetTester tester, Finder control) async {
      await tester.longPress(control);
      await tester.pumpAndSettle();
    }

    testWidgets('undo names itself', (tester) async {
      await pump(tester, UndoButton(onTap: () {}, enabled: true));
      expect(find.text('Undo'), findsNothing);
      await longPress(tester, find.byType(UndoButton));
      expect(find.text('Undo'), findsOneWidget);
    });

    testWidgets('a dimmed undo says why, not just that', (tester) async {
      await pump(tester, UndoButton(onTap: () {}, enabled: false));
      await longPress(tester, find.byType(UndoButton));
      expect(find.text('Undo: disabled'), findsOneWidget);
    });

    testWidgets('the overflow says Pause', (tester) async {
      await pump(tester, OverflowButton(onTap: () {}));
      await longPress(tester, find.byType(OverflowButton));
      expect(find.text('Pause'), findsOneWidget);
    });

    testWidgets('the tooltip and the screen reader use the same word',
        (tester) async {
      await pump(tester, OverflowButton(onTap: () {}, semanticLabel: 'Options'));
      expect(find.bySemanticsLabel('Options'), findsOneWidget);
      await longPress(tester, find.byType(OverflowButton));
      expect(find.text('Options'), findsOneWidget);
    });

    testWidgets('a long press does not also fire the tap', (tester) async {
      var taps = 0;
      await pump(tester, UndoButton(onTap: () => taps++, enabled: true));
      await longPress(tester, find.byType(UndoButton));
      expect(taps, 0);
    });

    testWidgets('the tooltip is drawn from tokens, not Material defaults',
        (tester) async {
      await pump(tester, OverflowButton(onTap: () {}));
      final tooltip = tester.widget<Tooltip>(
        find.descendant(
          of: find.byType(OverflowButton),
          matching: find.byType(Tooltip),
        ),
      );
      final palette = DallyPalettes.byId('ink');
      expect((tooltip.decoration as BoxDecoration).color, palette.surfaceAlt);
      expect(tooltip.textStyle?.color, palette.textPrimary);
    });
  });
}
