import 'package:dally/core/motion/motion.dart';
import 'package:dally/core/theme/dally_tokens.dart';
import 'package:dally/core/theme/palettes.dart';
import 'package:dally/core/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(MotionLevel level, Widget child) => MaterialApp(
      theme: ThemeData(
        useMaterial3: true,
        extensions: [DallyTokens.of(DallyPalettes.ofPreset(DallyPalettes.fallback))],
      ),
      home: MotionScope(
        level: level,
        systemOff: level == MotionLevel.off,
        child: Scaffold(body: Center(child: child)),
      ),
    );

void main() {
  group('device classification & level resolution', () {
    test('3.5 GB threshold classifies low-RAM vs normal devices cleanly', () {
      expect(classifyDevice(ramMb: 3583), DeviceClass.low);
      expect(classifyDevice(ramMb: 3584), DeviceClass.normal);
      expect(classifyDevice(ramMb: 4096), DeviceClass.normal);
      expect(classifyDevice(ramMb: 8192, lowRamFlag: true), DeviceClass.low);
      expect(classifyDevice(ramMb: null), DeviceClass.normal);
    });

    test('resolveMotionLevel enforces systemOff above user preference', () {
      expect(
        resolveMotionLevel(DeviceClass.low, pref: MotionPreference.auto),
        MotionLevel.subtle,
      );
      expect(
        resolveMotionLevel(DeviceClass.normal, pref: MotionPreference.auto),
        MotionLevel.expressive,
      );
      expect(
        resolveMotionLevel(DeviceClass.low, pref: MotionPreference.expressive),
        MotionLevel.expressive,
      );
      expect(
        resolveMotionLevel(
          DeviceClass.normal,
          pref: MotionPreference.expressive,
          systemOff: true,
        ),
        MotionLevel.off,
      );
    });
  });

  group('DallyHaptics throttle & scroll suppression', () {
    setUp(() {
      DallyHaptics.enabled = true;
      DallyHaptics.scrolling = false;
      DallyHaptics.reset();
    });

    test('suppresses during scroll and restores after', () {
      var calls = 0;
      var fakeMs = 1000;
      DallyHaptics.now = () => DateTime.fromMillisecondsSinceEpoch(fakeMs);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') calls++;
          return null;
        },
      );
      addTearDown(() {
        DallyHaptics.now = DateTime.now;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      DallyHaptics.tick();
      expect(calls, 1);

      fakeMs += 10; // under 50 ms throttle
      DallyHaptics.confirm();
      expect(calls, 1);

      fakeMs += 60; // past throttle, but scrolling
      DallyHaptics.scrolling = true;
      DallyHaptics.threshold();
      expect(calls, 1);

      DallyHaptics.scrolling = false;
      DallyHaptics.reject();
      expect(calls, 2);
    });
  });

  group('motion widgets across Expressive, Subtle, Off', () {
    for (final level in MotionLevel.values) {
      testWidgets('Pressable responds without errors at $level', (tester) async {
        var tapped = 0;
        await tester.pumpWidget(
          _host(
            level,
            Pressable(
              kind: PressKind.button,
              onTap: () => tapped++,
              builder: (context, radius, pressed) => Container(
                width: 120,
                height: 48,
                decoration: BoxDecoration(
                  color: context.tokens.accent,
                  borderRadius: BorderRadius.circular(radius),
                ),
                alignment: Alignment.center,
                child: const Text('Tap'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Tap'));
        await tester.pumpAndSettle();
        expect(tapped, 1);
      });

      testWidgets('ExpandCollapse settles cleanly at $level', (tester) async {
        var open = false;
        await tester.pumpWidget(
          _host(
            level,
            StatefulBuilder(
              builder: (context, setState) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () => setState(() => open = !open),
                    child: const Text('Toggle'),
                  ),
                  ExpandCollapse(
                    expanded: open,
                    child: const SizedBox(height: 40, child: Text('Inside')),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.tap(find.text('Toggle'));
        await tester.pumpAndSettle();
        expect(find.text('Inside'), findsOneWidget);
      });
    }

    testWidgets('ShapeLoader leaves zero active tickers in Off mode',
        (tester) async {
      await tester.pumpWidget(_host(MotionLevel.off, const ShapeLoader()));
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('ShapeLoader ticks smoothly in Expressive mode and stops cleanly',
        (tester) async {
      await tester.pumpWidget(
        _host(MotionLevel.expressive, const ShapeLoader()),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.binding.transientCallbackCount, greaterThan(0));

      await tester.pumpWidget(_host(MotionLevel.off, const SizedBox()));
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('AppButton morphs corner radius smoothly right after PointerDown',
        (tester) async {
      await tester.pumpWidget(
        _host(
          MotionLevel.expressive,
          AppButton(label: 'Press', onPressed: () {}),
        ),
      );
      double currentRadius() {
        final mat = tester.widget<Material>(
          find.descendant(
            of: find.byType(AppButton),
            matching: find.byType(Material),
          ),
        );
        final border = mat.shape! as RoundedRectangleBorder;
        return (border.borderRadius as BorderRadius).topLeft.x;
      }

      final mat0 = tester.widget<Material>(
        find.descendant(
          of: find.byType(AppButton),
          matching: find.byType(Material),
        ),
      );
      expect(mat0.animationDuration, Duration.zero);
      expect(currentRadius(), closeTo(24.0, 0.1));
      final gesture = await tester.startGesture(tester.getCenter(find.text('Press')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(currentRadius(), lessThan(20.0));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(currentRadius(), closeTo(24.0, 0.1));
    });
  });
}
