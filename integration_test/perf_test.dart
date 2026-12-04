import 'dart:io';

import 'package:dally/app.dart';
import 'package:dally/core/app_providers.dart';
import 'package:dally/core/storage/key_value_store.dart';
import 'package:dally/features/shell/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart' as widgets;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FrameRecorder {
  final List<_Sample> _samples = <_Sample>[];
  bool _attached = false;

  void attach() {
    if (_attached) return;
    _attached = true;
    SchedulerBinding.instance.addTimingsCallback((List<FrameTiming> timings) {
      final nowUs = DateTime.now().microsecondsSinceEpoch;
      for (final t in timings) {
        _samples.add(
          _Sample(
            tsUs: nowUs,
            buildMs: t.buildDuration.inMicroseconds / 1000.0,
            rasterMs: t.rasterDuration.inMicroseconds / 1000.0,
            totalMs: t.totalSpan.inMicroseconds / 1000.0,
          ),
        );
      }
    });
  }

  Map<String, dynamic> stats(int startUs, int endUs) {
    final slice = _samples
        .where((s) => s.tsUs >= startUs && s.tsUs <= endUs)
        .toList();
    if (slice.isEmpty) {
      return <String, dynamic>{
        'frames': 0,
        'p50_build_ms': 0.0,
        'p95_build_ms': 0.0,
        'max_build_ms': 0.0,
        'p50_raster_ms': 0.0,
        'p95_raster_ms': 0.0,
        'max_raster_ms': 0.0,
        'p50_total_ms': 0.0,
        'p95_total_ms': 0.0,
        'max_total_ms': 0.0,
        'gt_16ms': 0,
        'gt_32ms': 0,
      };
    }
    double r1(double v) => (v * 10).roundToDouble() / 10;
    double pct(List<double> sorted, double p) {
      if (sorted.isEmpty) return 0;
      final idx = ((sorted.length - 1) * p).round().clamp(0, sorted.length - 1);
      return sorted[idx];
    }

    final builds = slice.map((s) => s.buildMs).toList()..sort();
    final rasters = slice.map((s) => s.rasterMs).toList()..sort();
    final totals = slice.map((s) => s.totalMs).toList()..sort();
    return <String, dynamic>{
      'frames': slice.length,
      'p50_build_ms': r1(pct(builds, 0.5)),
      'p95_build_ms': r1(pct(builds, 0.95)),
      'max_build_ms': r1(builds.last),
      'p50_raster_ms': r1(pct(rasters, 0.5)),
      'p95_raster_ms': r1(pct(rasters, 0.95)),
      'max_raster_ms': r1(rasters.last),
      'p50_total_ms': r1(pct(totals, 0.5)),
      'p95_total_ms': r1(pct(totals, 0.95)),
      'max_total_ms': r1(totals.last),
      'gt_16ms': slice.where((s) => s.totalMs > 16.7).length,
      'gt_32ms': slice.where((s) => s.totalMs > 33.4).length,
    };
  }
}

class _Sample {
  const _Sample({
    required this.tsUs,
    required this.buildMs,
    required this.rasterMs,
    required this.totalMs,
  });

  final int tsUs;
  final double buildMs;
  final double rasterMs;
  final double totalMs;
}

Future<void> _settle(WidgetTester tester, {int ms = 600}) async {
  final end = DateTime.now().add(Duration(milliseconds: ms));
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final frames = _FrameRecorder()..attach();

  testWidgets('Dally profile benchmark', (tester) async {
    final results = <String, dynamic>{};
    binding.reportData = results;

    SharedPreferences.setMockInitialValues(<String, Object>{
      kWelcomeSeenKey: true,
    });
    final store = await KeyValueStore.open();

    Future<Map<String, dynamic>> measure(Future<void> Function() action) async {
      final t0 = DateTime.now().microsecondsSinceEpoch;
      await action();
      final t1 = DateTime.now().microsecondsSinceEpoch;
      return frames.stats(t0, t1);
    }

    final sw = Stopwatch()..start();
    results['boot'] = await measure(() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [keyValueStoreProvider.overrideWithValue(store)],
          child: const DallyApp(),
        ),
      );
      while (find.byType(HomeScreen).evaluate().isEmpty &&
          sw.elapsedMilliseconds < 30000) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await _settle(tester, ms: 800);
    });
    results['boot_ms'] = sw.elapsedMilliseconds;
    results['rss_boot_mb'] =
        (ProcessInfo.currentRss / (1024 * 1024) * 10).roundToDouble() / 10;

    // Home scroll
    final homeScrollable = find
        .descendant(
          of: find.byType(HomeScreen),
          matching: find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          ),
        )
        .first;

    results['home_scroll'] = await measure(() async {
      for (var i = 0; i < 4; i++) {
        await tester.fling(homeScrollable, const Offset(0, -600), 3000);
        await _settle(tester, ms: 600);
      }
      for (var i = 0; i < 4; i++) {
        await tester.fling(homeScrollable, const Offset(0, 600), 3000);
        await _settle(tester, ms: 600);
      }
    });

    // Rebuild count during Home scroll
    widgets.debugProfileBuildsEnabled = true;
    await binding.traceAction(() async {
      for (var i = 0; i < 3; i++) {
        await tester.fling(homeScrollable, const Offset(0, -600), 3000);
        await _settle(tester, ms: 500);
      }
      for (var i = 0; i < 3; i++) {
        await tester.fling(homeScrollable, const Offset(0, 600), 3000);
        await _settle(tester, ms: 500);
      }
    }, reportKey: 'rebuilds_home_scroll');
    widgets.debugProfileBuildsEnabled = false;

    // Theme picker + theme switch
    results['theme_switch'] = await measure(() async {
      await tester.tap(find.byTooltip('Change theme'));
      await _settle(tester, ms: 500);
      if (find.text('Ember').evaluate().isNotEmpty) {
        await tester.tap(find.text('Ember').first);
        await _settle(tester, ms: 500);
      }
      if (find.byTooltip('Back').evaluate().isNotEmpty) {
        await tester.tap(find.byTooltip('Back').first);
        await _settle(tester, ms: 500);
      }
    });

    // Open 2048 game setup -> start -> 5 swipes -> pause -> home
    results['game_2048'] = await measure(() async {
      await tester.scrollUntilVisible(
        find.text('2048').first,
        300,
        scrollable: homeScrollable,
      );
      await tester.tap(find.text('2048').first);
      await _settle(tester, ms: 500);
      if (find.text('Start').evaluate().isNotEmpty) {
        await tester.tap(find.text('Start').first);
        await _settle(tester, ms: 500);
      }
      final box = tester.getRect(find.byType(Scaffold).last);
      for (final d in const [
        Offset(-120, 0),
        Offset(0, 120),
        Offset(120, 0),
        Offset(0, -120),
        Offset(-120, 0),
      ]) {
        await tester.flingFrom(box.center, d, 800);
        await _settle(tester, ms: 350);
      }
      if (find.byTooltip('Pause').evaluate().isNotEmpty) {
        await tester.tap(find.byTooltip('Pause').first);
        await _settle(tester, ms: 400);
        if (find.textContaining('Back to games').evaluate().isNotEmpty) {
          await tester.tap(find.textContaining('Back to games').first);
          await _settle(tester, ms: 400);
        }
      }
    });

    results['rss_end_mb'] =
        (ProcessInfo.currentRss / (1024 * 1024) * 10).roundToDouble() / 10;
  });
}
