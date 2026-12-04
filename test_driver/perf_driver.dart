import 'dart:convert';
import 'dart:io';

import 'package:flutter_driver/flutter_driver.dart' as driver;
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() async {
  await integrationDriver(
    responseDataCallback: (Map<String, dynamic>? data) async {
      if (data == null) return;
      final outPath =
          Platform.environment['PERF_OUT'] ?? 'build/perf_summary.json';
      final file = File(outPath);
      await file.parent.create(recursive: true);
      final summary = <String, dynamic>{
        'recorded_at': DateTime.now().toIso8601String(),
      };
      for (final entry in data.entries) {
        if (entry.value is Map<String, dynamic> &&
            (entry.value as Map<String, dynamic>)['type'] == 'Timeline') {
          final timeline = driver.Timeline.fromJson(
            entry.value as Map<String, dynamic>,
          );
          final events = timeline.events ?? const <driver.TimelineEvent>[];
          var builds = 0;
          for (final e in events) {
            if (e.phase == 'B' &&
                (e.name == 'BUILD' ||
                    (e.name != null && e.name!.startsWith('Build')))) {
              builds++;
            }
          }
          summary['${entry.key}_events'] = events.length;
          summary['${entry.key}_builds'] = builds;
        } else {
          summary[entry.key] = entry.value;
        }
      }
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(summary),
      );
      stdout.writeln('PERF_SUMMARY_WRITTEN=$outPath');
    },
  );
}
