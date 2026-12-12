import 'package:flutter_driver/flutter_driver.dart' as driver;
import 'package:integration_test/integration_test_driver.dart';

/// Writes one frame-timing summary per traced action to build/.
Future<void> main() => integrationDriver(
      responseDataCallback: (data) async {
        if (data == null) return;
        for (final entry in data.entries) {
          final timeline = driver.Timeline.fromJson(entry.value as Map<String, dynamic>);
          final summary = driver.TimelineSummary.summarize(timeline);
          await summary.writeTimelineToFile(entry.key, pretty: true, includeSummary: true);
        }
      },
    );
