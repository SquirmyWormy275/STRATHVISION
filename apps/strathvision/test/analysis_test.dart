import 'dart:convert';

import 'package:analysis_engine/analysis_engine.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:strathvision/analysis/analysis_controller.dart';
import 'package:strathvision/data/database.dart';
import 'package:strathvision/main.dart';
import 'package:strathvision/packs/placeholder_pack.dart';

import 'support/fake_stage_player.dart';

/// Inspect all measurement rows, including those below the readable viewport.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late List<FakeStagePlayer> players;
  late List<String> clipQueue;
  late List<ClipSource> requests;
  late List<Map<String, Object?>> outputs;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    players = [];
    clipQueue = [];
    requests = [];
    outputs = [];
  });
  tearDown(() => db.close());

  AnalysisRunner recording(AnalysisEngine engine) => (clip, patches, reference) async {
    requests.add(clip);
    final detail = await engine.analyzeDetailed(clip);
    outputs.add(jsonDecode(jsonEncode(detail.outcome.toJson())) as Map<String, Object?>);
    return detail;
  };
  Future<void> unmountApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  }
  Future<void> pumpApp(WidgetTester tester, AnalysisRunner runner,
      {Size size = const Size(1600, 1000)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() => unmountApp(tester));
    await tester.runAsync(() => db.setSetting(AppDatabase.activeEventKey, placeholderPack.key));
    await tester.pumpWidget(StrathvisionApp(
      db: db,
      packs: [placeholderDefinition],
      sourceSignature: (path) async => 'test:$path',
      pickClip: () async => clipQueue.isEmpty ? null : clipQueue.removeAt(0),
      playerFactory: () {
        final player = FakeStagePlayer();
        players.add(player);
        return player;
      },
      analysisRunner: runner,
    ));
    await tester.pumpAndSettle();
  }
  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }
  Future<void> inspectRow(WidgetTester tester, String key) async {
    final scrollable = find.descendant(
      of: find.byKey(const Key('analysis-panel')),
      matching: find.byType(Scrollable),
    ).first;
    await tester.scrollUntilVisible(find.byKey(Key(key)), 120, scrollable: scrollable);
    await tester.pumpAndSettle();
    expect(find.byKey(Key(key)), findsOneWidget);
  }

  final pack = placeholderPack.analysisPack;
  testWidgets('Analyze shows a valid Metric Vector for the active clip', (tester) async {
    await pumpApp(tester, recording(AnalysisEngine(pack: pack)));
    expect(find.byKey(const Key('analyze')), findsNothing);
    clipQueue.add('/clips/session.mp4');
    await tap(tester, 'open-workspace');
    await tap(tester, 'analyze');
    expect(requests.single.durationMs, 20000);
    expect(requests.single.fps, 30);
    expect(requests.single.path, '/clips/session.mp4');
    final json = outputs.single;
    expect(validateMetricVector(json), isEmpty);
    expect(json['specialist_residuals'], contains('slope_residual'));
    expect(find.byKey(const Key('analysis-panel')), findsOneWidget);
    expect(find.byKey(const Key('analysis-observation')), findsOneWidget);
    await tap(tester, 'analysis-evidence');
    for (final key in (json['metrics'] as Map).keys) {
      await inspectRow(tester, 'metric-$key');
    }
    await inspectRow(tester, 'residual-slope_residual');
    await tap(tester, 'step-forward');
    expect(players[0].position, FakeStagePlayer.frame);
    await tap(tester, 'analysis-close');
    expect(find.byKey(const Key('analysis-panel')), findsNothing);
    await unmountApp(tester);
  });
  testWidgets('failure shows the Error Contract and review keeps working', (tester) async {
    await pumpApp(tester, recording(AnalysisEngine(
      pack: pack, pose: const StubPoseEstimator(confidence: 0.2),
    )));
    clipQueue.add('/clips/dark.mp4');
    await tap(tester, 'open-workspace');
    await tap(tester, 'analyze');
    expect(validateAnalysisError(outputs.single), isEmpty);
    expect(outputs.single['error_code'], 'LOW_POSE_CONFIDENCE');
    expect(find.byKey(const Key('analysis-error')), findsOneWidget);
    expect(find.text('LOW_POSE_CONFIDENCE'), findsOneWidget);
    expect(find.text('Review tools keep working without analysis.'), findsOneWidget);
    await tap(tester, 'step-forward');
    expect(players[0].position, FakeStagePlayer.frame);
    await unmountApp(tester);
  });
  testWidgets('narrow observation preserves both clips and their playheads', (tester) async {
    await pumpApp(tester, recording(AnalysisEngine(pack: pack)), size: const Size(420, 900));
    clipQueue.addAll(['/clips/session.mp4', '/clips/reference.mp4']);
    await tap(tester, 'open-workspace');
    await tap(tester, 'load-B');
    players[0].jumpTo(const Duration(seconds: 3));
    players[1].jumpTo(const Duration(seconds: 5));
    await tap(tester, 'analyze');
    final panel = tester.getRect(find.byKey(const Key('analysis-panel')));
    final reference = tester.getRect(find.byKey(const Key('stage-A')));
    final subject = tester.getRect(find.byKey(const Key('stage-B')));
    expect(panel.overlaps(reference), isFalse);
    expect(panel.overlaps(subject), isFalse);
    expect(reference.bottom, lessThan(subject.top));
    expect(reference.height + subject.height, greaterThan(panel.height));
    expect(find.byKey(const Key('analysis-observation')), findsOneWidget);
    await tap(tester, 'analysis-close');
    expect(find.byKey(const Key('stage-A')), findsOneWidget);
    expect(find.byKey(const Key('stage-B')), findsOneWidget);
    expect(players[0].position, const Duration(seconds: 3));
    expect(players[1].position, const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
    await unmountApp(tester);
  });
  testWidgets('native startup failure stays visible and can be retried on phone', (tester) async {
    var attempts = 0;
    await pumpApp(tester, (clip, patches, reference) async {
      if (++attempts == 1) {
        throw ArgumentError('Failed to lookup symbol OrtGetApiBase');
      }
      return AnalysisEngine(pack: pack).analyzeDetailed(clip);
    }, size: const Size(420, 900));
    clipQueue.add('/clips/session.mp4');
    await tap(tester, 'open-workspace');
    await tap(tester, 'analyze');
    expect(find.byKey(const Key('analysis-error')), findsOneWidget);
    expect(find.text('ANALYSIS_UNAVAILABLE'), findsOneWidget);
    expect(find.text('Not analyzed yet'), findsNothing);
    expect(find.byKey(const Key('analysis-rerun')), findsOneWidget);
    await tap(tester, 'analysis-rerun');
    expect(attempts, 2);
    expect(find.byKey(const Key('analysis-error')), findsNothing);
    expect(find.byKey(const Key('analysis-observation')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountApp(tester);
  });
  testWidgets('failed rerun replaces stale measurements and keeps review usable', (tester) async {
    var attempts = 0;
    await pumpApp(tester, (clip, patches, reference) async {
      if (++attempts > 1) throw StateError('Native inference failed');
      return AnalysisEngine(pack: pack).analyzeDetailed(clip);
    });
    clipQueue.add('/clips/session.mp4');
    await tap(tester, 'open-workspace');
    await tap(tester, 'analyze');
    expect(find.byKey(const Key('analysis-observation')), findsOneWidget);
    await tap(tester, 'analysis-rerun');
    expect(find.byKey(const Key('analysis-error')), findsOneWidget);
    expect(find.byKey(const Key('analysis-metrics')), findsNothing);
    expect(tester.takeException(), isNull);
    await tap(tester, 'step-forward');
    expect(players[0].position, FakeStagePlayer.frame);
    await unmountApp(tester);
  });
  testWidgets('unavailable restored video is rejected before native analysis', (tester) async {
    await pumpApp(tester, recording(AnalysisEngine(pack: pack)));
    clipQueue.add('/clips/session.mp4');
    await tap(tester, 'open-workspace');
    await players[0].close();
    await tester.pumpAndSettle();
    await tap(tester, 'analyze');
    expect(requests, isEmpty);
    expect(find.text('This video is unavailable. Add the clip again before analyzing.'), findsOneWidget);
    expect(find.byKey(const Key('analysis-rerun')), findsOneWidget);
    await unmountApp(tester);
  });
  testWidgets('Analyze refreshes previously displayed measurements', (tester) async {
    var attempts = 0;
    await pumpApp(tester, (clip, patches, reference) async {
      if (++attempts > 1) throw StateError('The replacement footage cannot be analyzed');
      return AnalysisEngine(pack: pack).analyzeDetailed(clip);
    });
    clipQueue.add('/clips/session.mp4');
    await tap(tester, 'open-workspace');
    await tap(tester, 'analyze');
    await tap(tester, 'analysis-close');
    expect(find.byTooltip('Analyze again'), findsOneWidget);
    await tap(tester, 'analyze');
    expect(attempts, 2, reason: 'Analyze must not silently reopen old measurements.');
    expect(find.byKey(const Key('analysis-error')), findsOneWidget);
    expect(find.byKey(const Key('analysis-metrics')), findsNothing);
    await unmountApp(tester);
  });
  testWidgets('results follow the active stage', (tester) async {
    await pumpApp(tester, recording(AnalysisEngine(pack: pack)));
    clipQueue.addAll(['/clips/a.mp4', '/clips/b.mp4']);
    await tap(tester, 'open-workspace');
    await tap(tester, 'analyze');
    await tap(tester, 'load-B');
    expect(find.text('Not analyzed yet'), findsOneWidget);
    await tap(tester, 'analyze');
    expect(requests.map((r) => r.path), ['/clips/a.mp4', '/clips/b.mp4']);
    expect(requests[0].clipId, isNot(requests[1].clipId));
    await unmountApp(tester);
  });
  test('isolate runner returns a valid Metric Vector', () async {
    final out = await isolateRunner(pack)(
      const ClipSource(clipId: 'c1', path: '/clips/a.mp4', durationMs: 8000, fps: 25),
      const [], const {},
    );
    expect(out.outcome, isA<AnalysisSuccess>());
    expect(validateMetricVector(out.outcome.toJson()), isEmpty);
    expect(out.features, hasLength(featureWidth));
  });
  test('placeholder pack analysis section is valid and domain-neutral', () {
    expect(pack.phases, hasLength(3));
    expect(pack.metrics, hasLength(4));
    for (final metric in pack.metrics) {
      expect(placeholderPack.metricLabel(metric.key), isNot(metric.key));
    }
  });
}
