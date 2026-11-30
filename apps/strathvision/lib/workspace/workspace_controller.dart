import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../profiles/source_identity.dart';
import 'project.dart';
import 'review_geometry.dart';
import 'review_presentation.dart';
import 'stage_player.dart';

enum Stage { a, b }

abstract class ProjectStore {
  Future<void> saveProject(Project project);
}

/// Workspace Events contract: playback, sync, annotation and reversible marks.
class WorkspaceController extends ChangeNotifier {
  WorkspaceController({
    required Project project,
    required this.store,
    required StagePlayer playerA,
    required StagePlayer playerB,
    List<String> attributes = const [],
    this.packId,
    this.eventId,
    DateTime Function()? clock,
    ReviewPresentation presentation = const ReviewPresentation(),
    this.sourceSignature,
    this.driftTolerance = const Duration(milliseconds: 40),
    this.driftCheckInterval = const Duration(milliseconds: 250),
  }) : _project = project, // ignore: prefer_initializing_formals
       _players = {Stage.a: playerA, Stage.b: playerB},
       _attributes = List.of(attributes),
       _activeAttribute = attributes.isEmpty ? null : attributes.first,
       _clock = clock ?? DateTime.now,
       _splitFraction = presentation.splitFraction,
       _controlsPinned = presentation.controlsPinned,
       _views = Map.of(presentation.views),
       _loop = presentation.loop {
    for (final s in Stage.values) {
      _subs.add(
        _players[s]!.changes.listen((_) {
          _notify();
          if (_driftTimer != null) _maybeWrapLoop();
        }),
      );
    }
  }
  final ProjectStore store;
  final Future<String?> Function(String path)? sourceSignature;
  final _signatures = <Stage, (String, String)>{};
  final Map<String, SourceView> _views;
  ReviewLoop? _loop;
  bool _controlsPinned;
  double _splitFraction;
  bool _zoomLinked = false;
  Future<void>? _loopWrap;
  String? packId, eventId;
  final Duration driftTolerance, driftCheckInterval;
  final DateTime Function() _clock;
  final Map<Stage, StagePlayer> _players;
  final List<StreamSubscription<void>> _subs = [];
  final _undo = <({Project snapshot, String? drawingId})>[];
  static const _uuid = Uuid();
  Project _project;
  Stage _activeStage = Stage.a;
  final List<String> _attributes;
  String? _activeAttribute;
  Timer? _driftTimer;
  bool _disposed = false;
  Future<void> _pendingInputs = Future<void>.value();
  Future<void> _writes = Future<void>.value();
  int _revision = 0, _savedRevision = 0;

  /// Domain writes are ordered. Resume timers never write Project JSON.
  Future<void> _persist(Project snapshot, int revision) {
    final write = _writes.then((_) async {
      await store.saveProject(snapshot);
      if (revision > _savedRevision) _savedRevision = revision;
    });
    _writes = write.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return write;
  }

  Future<void> flush() async {
    await _pendingInputs;
    await _writes;
    if (_savedRevision < _revision) await _persist(_project, _revision);
  }

  /// Only future marks use a newly chosen context; historical marks are immutable.
  void configureContext({
    String? packId,
    String? eventId,
    required List<String> attributes,
    String? selectedAttribute,
  }) {
    this.packId = packId;
    this.eventId = eventId;
    _attributes
      ..clear()
      ..addAll(attributes);
    _activeAttribute = attributes.contains(selectedAttribute)
        ? selectedAttribute
        : attributes.firstOrNull;
    _notify();
  }

  Duration displayedPosition(Stage stage) {
    final current = player(stage);
    return current is MediaKitStagePlayer
        ? current.decoderPosition
        : current.position;
  }

  Future<bool> settleFrames() async {
    for (final stage in locked ? Stage.values : [activeStage]) {
      final current = player(stage);
      if (current is MediaKitStagePlayer && !await current.settleSeek()) {
        return false;
      }
    }
    return true;
  }

  Project get project => _project;
  Stage get activeStage => _activeStage;
  StagePlayer player(Stage s) => _players[s]!;
  Clip? clipOn(Stage s) => _project.clipById(_stageClipId(s));
  SyncRelationship? get sync => _project.activeSync;
  bool get locked => _project.workspace.locked && sync != null;
  bool get mirrorB => _project.workspace.mirrorB;
  double get rate => _project.workspace.playbackRate;
  bool get canUndo => _undo.isNotEmpty;
  bool get playing =>
      (_loopWrap != null && _driftTimer != null) ||
      Stage.values.any((s) => player(s).playing);
  List<String> get attributes => List.unmodifiable(_attributes);
  String? get activeAttribute => _activeAttribute;
  bool get hasBothClips => clipOn(Stage.a) != null && clipOn(Stage.b) != null;
  List<Mark> marksFor(Stage s) {
    final id = _stageClipId(s);
    return _project.marks.where((m) => m.clipId == id).toList();
  }

  double get splitFraction => _splitFraction;
  bool get controlsPinned => _controlsPinned;
  bool get zoomLinked => _zoomLinked;
  Map<String, SourceView> get savedViews => Map.unmodifiable(_views);
  ReviewLoop? get savedLoop => _loop;

  Future<void> setSplitFraction(double fraction) async {
    if (!fraction.isFinite) return;
    _splitFraction = fraction.clamp(0.2, 0.8);
    _notify();
  }

  Future<void> setControlsPinned(bool pinned) async {
    _controlsPinned = pinned;
    _notify();
  }

  /// Only associate saved geometry with a successfully opened, verified source.
  String? loadedSignature(Stage stage) {
    final loaded = _signatures[stage];
    return loaded != null && loaded.$1 == _stageClipId(stage)
        ? loaded.$2
        : null;
  }

  void invalidateLoadedSignature(Stage stage) {
    if (_signatures.remove(stage) != null) _notify();
  }

  Future<String?> _signature(Clip clip) async {
    try {
      return await sourceSignature?.call(clip.path);
    } catch (_) {
      return null;
    }
  }

  Future<String?> _verifiedSignature(Stage stage, Clip clip) async {
    final current = await _signature(clip);
    if (_disposed || clipOn(stage)?.clipId != clip.clipId) return null;
    if (current != loadedSignature(stage)) {
      invalidateLoadedSignature(stage);
      return null;
    }
    return current;
  }

  ReviewView viewFor(Stage stage) {
    final clipId = _stageClipId(stage);
    final saved = _views[clipId];
    return saved != null && saved.signature == loadedSignature(stage)
        ? saved.view
        : const ReviewView();
  }

  void setZoomLinked(bool enabled) {
    _zoomLinked = enabled;
    _notify();
  }

  Future<void> setView(Stage stage, ReviewView view) async {
    final clip = clipOn(stage);
    if (clip == null || !player(stage).hasMedia) return;
    if (!view.scale.isFinite || !view.panX.isFinite || !view.panY.isFinite) {
      return;
    }
    final signature = await _verifiedSignature(stage, clip);
    if (signature == null) {
      throw StateError('Reopen the source before saving a view.');
    }
    final previous = viewFor(stage);
    final next = ReviewView.bounded(view.scale, view.panX, view.panY);
    final other = stage == Stage.a ? Stage.b : Stage.a;
    final otherId = _stageClipId(other);
    final otherSignature = loadedSignature(other);

    if (_zoomLinked &&
        otherId != null &&
        otherId != clip.clipId &&
        otherSignature != null &&
        next.scale != previous.scale) {
      final companion = viewFor(other);
      _views[otherId] = SourceView(
        otherSignature,
        ReviewView.bounded(
          companion.scale * next.scale / previous.scale,
          companion.panX,
          companion.panY,
        ),
      );
    }
    _views[clip.clipId] = SourceView(signature, next);
    _notify();
  }

  Future<void> resetView(Stage stage) async {
    if (_views.remove(_stageClipId(stage)) != null) _notify();
  }

  List<VisualAnnotation> drawingsFor(Stage stage) {
    final id = _stageClipId(stage), time = displayedPosition(stage);
    return [
      for (final drawing in _project.visualAnnotations)
        if (drawing.clipId == id &&
            drawing.sourceSignature == loadedSignature(stage) &&
            drawing.appliesAt(time))
          drawing,
    ];
  }

  VisualAnnotation? _lastDrawing(Stage stage) {
    final id = _stageClipId(stage), signature = loadedSignature(stage);
    if (id == null || signature == null) return null;
    return _project.visualAnnotations.reversed
        .where(
          (drawing) =>
              drawing.clipId == id && drawing.sourceSignature == signature,
        )
        .firstOrNull;
  }

  bool canUndoDrawing(Stage stage) => _lastDrawing(stage) != null;

  Future<void> undoDrawing(Stage stage) async {
    await _pendingInputs;
    final clip = clipOn(stage), latest = _lastDrawing(stage);
    if (clip == null || latest == null) return;
    if (await _verifiedSignature(stage, clip) == null) {
      throw StateError('Reopen the source before removing a drawing.');
    }
    // Preserve the rest of session history and prevent a later unrelated undo
    // from resurrecting this drawing.
    Project withoutDrawing(Project snapshot) => snapshot.copyWith(
      visualAnnotations: [
        for (final drawing in snapshot.visualAnnotations)
          if (drawing.annotationId != latest.annotationId) drawing,
      ],
    );
    _undo.removeWhere((entry) => entry.drawingId == latest.annotationId);
    for (var i = 0; i < _undo.length; i++) {
      final entry = _undo[i];
      _undo[i] = (
        snapshot: withoutDrawing(entry.snapshot),
        drawingId: entry.drawingId,
      );
    }
    await _commit(withoutDrawing(_project), undoable: false);
  }

  Future<void> draw(
    Stage stage,
    DrawingKind kind,
    List<VideoPoint> points, {
    required String clipId,
    required Duration time,
  }) {
    final vertices = List<VideoPoint>.of(points);
    final work = _pendingInputs.then(
      (_) => _draw(stage, kind, vertices, clipId, time),
    );
    _pendingInputs = work.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return work;
  }

  Future<void> _draw(
    Stage stage,
    DrawingKind kind,
    List<VideoPoint> points,
    String clipId,
    Duration time,
  ) async {
    final clip = clipOn(stage), current = player(stage);
    if (clip == null ||
        clip.clipId != clipId ||
        playing ||
        _disposed ||
        !current.hasMedia ||
        points.length != kind.vertices ||
        points.any((p) => !p.valid)) {
      return;
    }
    if (!await settleFrame(stage)) {
      throw StateError('Wait for the frame to settle.');
    }
    final position = displayedPosition(stage);
    if (position != time) throw StateError('The drawing frame moved.');
    final signature = await _verifiedSignature(stage, clip);
    if (signature == null) {
      throw StateError('Reopen the source before drawing.');
    }
    final fps = current is MediaKitStagePlayer
        ? await current.detectedFrameRate()
        : await current.frameRate();
    if (_disposed ||
        playing ||
        displayedPosition(stage) != position ||
        clipOn(stage)?.clipId != clip.clipId ||
        loadedSignature(stage) != signature) {
      return;
    }
    final cadence = fps != null && fps.isFinite && fps >= 1 && fps <= 1000
        ? Duration(microseconds: (1e6 / fps).round())
        : null;
    final drawing = VisualAnnotation(
      annotationId: _uuid.v4(),
      clipId: clip.clipId,
      sourceSignature: signature,
      time: position,
      frameDuration: cadence,
      kind: kind,
      points: points,
    );
    await _commit(
      _project.copyWith(
        visualAnnotations: [..._project.visualAnnotations, drawing],
      ),
      drawingId: drawing.annotationId,
    );
  }

  Future<bool> settleFrame(Stage stage) async {
    final current = player(stage);
    return current is! MediaKitStagePlayer || await current.settleSeek();
  }

  DurationRange? get linkedRange {
    final relationship = sync;
    if (!locked || relationship == null) return null;
    final a = player(Stage.a).duration, b = player(Stage.b).duration;
    if (a <= Duration.zero || b <= Duration.zero) return null;
    final offset = Duration(milliseconds: relationship.offsetMs);
    final start = offset < Duration.zero ? -offset : Duration.zero;
    final end = a < b - offset ? a : b - offset;
    return end > start ? DurationRange(start, end) : null;
  }

  DurationRange? get activeLoop {
    final range = linkedRange, loop = _loop, s = sync;
    if (range == null ||
        loop == null ||
        s == null ||
        loop.clipAId != s.clipAId ||
        loop.clipBId != s.clipBId ||
        loop.offsetMs != s.offsetMs ||
        loop.signatureA != loadedSignature(Stage.a) ||
        loop.signatureB != loadedSignature(Stage.b) ||
        loop.start < range.start ||
        loop.end > range.end) {
      return null;
    }
    return loop;
  }

  Future<void> setLoop(Duration start, Duration end) async {
    final range = linkedRange, s = sync;
    if (range == null || s == null) return;
    final a = clipOn(Stage.a)!, b = clipOn(Stage.b)!;
    final aSignature = await _verifiedSignature(Stage.a, a);
    final bSignature = await _verifiedSignature(Stage.b, b);
    if (sync != s || !locked) return;
    if (aSignature == null || bSignature == null) {
      throw StateError('Reopen both sources before setting a loop.');
    }
    // Persist whole milliseconds without rounding outside the common interval.
    final startMs = (start.inMicroseconds + 999) ~/ 1000;
    final endMs = end.inMilliseconds;
    final lower = Duration(milliseconds: startMs);
    final upper = Duration(milliseconds: endMs);
    if (lower < range.start || upper > range.end || lower >= upper) return;
    _loop = ReviewLoop(
      lower,
      upper,
      clipAId: s.clipAId,
      clipBId: s.clipBId,
      signatureA: aSignature,
      signatureB: bSignature,
      offsetMs: s.offsetMs,
    );
    _notify();
    if (playing) _maybeWrapLoop();
  }

  Future<void> clearLoop() async {
    _loop = null;
    await _loopWrap;
    _notify();
  }

  Future<void> adjustOffset(Duration delta) async {
    final old = sync;
    if (old == null || delta.inMilliseconds == 0) return;
    final a = player(Stage.a).duration.inMilliseconds;
    final b = player(Stage.b).duration.inMilliseconds;
    if (a <= 0 || b <= 0) return;
    final revised = (old.offsetMs + delta.inMilliseconds).clamp(1 - a, b - 1);
    if (revised == old.offsetMs) return;
    await _pauseAll();
    if (sync != old) return;
    _loop = null;
    await _commit(
      _project.copyWith(
        syncRelationships: [
          for (final item in _project.syncRelationships)
            if (item == old)
              SyncRelationship(
                clipAId: old.clipAId,
                clipBId: old.clipBId,
                offsetMs: revised,
                createdAt: _clock(),
              )
            else
              item,
        ],
      ),
    );
    if (locked) await _alignB();
  }

  String? _stageClipId(Stage s) => s == Stage.a
      ? _project.workspace.stageAClipId
      : _project.workspace.stageBClipId;

  Future<void> restore() async {
    for (final s in Stage.values) {
      final clip = clipOn(s);
      if (clip != null) await _openSource(s, clip);
    }
    for (final s in Stage.values) {
      await player(s).setRate(rate);
    }
    if (locked) await _alignB();
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    _driftTimer?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _commit(
    Project next, {
    bool undoable = true,
    String? drawingId,
  }) async {
    if (undoable) _undo.add((snapshot: _project, drawingId: drawingId));
    _project = next;
    _notify();
    await _persist(_project, ++_revision);
  }

  void setActiveStage(Stage s) {
    _activeStage = s;
    _notify();
  }

  Future<void> loadClip(Stage stage, String path) async {
    await _pauseAll();
    var clips = _project.clips;
    var clip = clips.where((c) => c.path == path).firstOrNull;
    if (clip == null) {
      clip = Clip(
        clipId: _uuid.v4(),
        path: path,
        displayName: p.basenameWithoutExtension(path),
        addedAt: _clock(),
      );
      clips = [...clips, clip];
    }
    final id = clip.clipId;
    final ws = stage == Stage.a
        ? _project.workspace.copyWith(stageAClipId: () => id)
        : _project.workspace.copyWith(stageBClipId: () => id);
    final previous = clipOn(stage), previousPosition = player(stage).position;
    try {
      await _openSource(stage, clip);
      await player(stage).setRate(rate);
    } catch (_) {
      if (previous != null && previous.path != path) {
        try {
          await _openSource(stage, previous);
          await player(stage).setRate(rate);
          await player(stage).seek(previousPosition);
        } catch (_) {
          /* Retain the original reference and recovery controls. */
        }
      }
      rethrow;
    }
    if (previous?.clipId != id) _loop = null;
    _activeStage = stage;
    await _commit(_project.copyWith(clips: clips, workspace: ws));
    if (locked) await _alignB();
  }

  /// Hide a stage without deleting footage, marks or saved sync relationships.
  Future<void> clearStage(Stage stage) async {
    if (clipOn(stage) == null) return;
    await _pauseAll();
    final ws = stage == Stage.a
        ? _project.workspace.copyWith(stageAClipId: () => null)
        : _project.workspace.copyWith(stageBClipId: () => null);
    await player(stage).close();
    _signatures.remove(stage);
    _loop = null;
    _activeStage = stage == Stage.a ? Stage.b : Stage.a;
    await _commit(_project.copyWith(workspace: ws));
  }

  Map<String, Object?>? athleteFor(String clipId) =>
      _project.clipById(clipId)?.athlete;
  Future<void> setAthlete(String clipId, Map<String, Object?>? athlete) async {
    if (_project.clipById(clipId) == null) return;
    await _commit(
      _project.copyWith(
        clips: [
          for (final c in _project.clips)
            c.clipId == clipId ? c.withAthlete(athlete) : c,
        ],
      ),
    );
  }

  /// Locked seeks align from the requested A target, not stale decoder state.
  Future<void> scrub(Stage stage, Duration position) async {
    await _loopWrap;
    _activeStage = stage;
    final s = sync;
    if (locked && s != null) {
      final a = stage == Stage.a
          ? position
          : position - Duration(milliseconds: s.offsetMs);
      final aTarget = _clamp(Stage.a, a);
      await _seekPair(aTarget);
    } else {
      await player(stage).seek(_clamp(stage, position));
    }
    _notify();
  }

  Future<void> setSyncPoint() async {
    final a = _stageClipId(Stage.a), b = _stageClipId(Stage.b);
    if (a == null || b == null) return;
    if (!player(Stage.a).hasMedia || !player(Stage.b).hasMedia) return;
    await _pauseAll(align: false);
    if (!await settleFrame(Stage.a) || !await settleFrame(Stage.b)) {
      throw StateError('Wait for both frames to settle.');
    }
    final offset =
        displayedPosition(Stage.b).inMilliseconds -
        displayedPosition(Stage.a).inMilliseconds;
    if (sync?.offsetMs != offset) _loop = null;
    final rel = SyncRelationship(
      clipAId: a,
      clipBId: b,
      offsetMs: offset,
      createdAt: _clock(),
    );
    await _commit(
      _project.copyWith(
        syncRelationships: [
          for (final r in _project.syncRelationships)
            if (!r.pairs(a, b)) r,
          rel,
        ],
        workspace: _project.workspace.copyWith(locked: true),
      ),
    );
  }

  Future<void> clearSync() async {
    final a = _stageClipId(Stage.a), b = _stageClipId(Stage.b);
    if (sync == null) return;
    await _pauseAll();
    _loop = null;
    await _commit(
      _project.copyWith(
        syncRelationships: [
          for (final r in _project.syncRelationships)
            if (!r.pairs(a, b)) r,
        ],
        workspace: _project.workspace.copyWith(locked: false),
      ),
    );
  }

  Future<void> setLocked(bool value) async {
    if (value && sync == null) return;
    if (value == _project.workspace.locked) return;
    final resume = playing;
    await _pauseAll();
    await _commit(
      _project.copyWith(workspace: _project.workspace.copyWith(locked: value)),
      undoable: false,
    );
    if (resume) {
      await play();
    } else if (value) {
      await _alignB();
    }
  }

  Future<void> togglePlay() => playing ? _pauseAll() : play();
  Future<void> play() async {
    if (locked) {
      await _playLocked();
    } else {
      await player(_activeStage).play();
    }
    _notify();
  }

  Future<void> _playLocked() async {
    final loop = activeLoop;
    if (loop != null && !loop.contains(player(Stage.a).position)) {
      await _seekPair(loop.start);
    } else {
      await _alignB();
    }
    await _resumePair();
    _startDriftCorrection();
  }

  Future<void> pause() => _pauseAll();
  Future<void> _pauseAll({bool align = true}) async {
    _stopDriftCorrection();
    await _loopWrap;
    for (final s in Stage.values) {
      if (player(s).playing) await player(s).pause();
    }
    if (align && locked) await _alignB();
    _notify();
  }

  Future<void> setRate(double value) async {
    await _loopWrap;
    for (final s in Stage.values) {
      await player(s).setRate(value);
    }
    await _commit(
      _project.copyWith(
        workspace: _project.workspace.copyWith(playbackRate: value),
      ),
      undoable: false,
    );
    if (locked) await _alignB();
  }

  Future<void> stepFrame({required bool forward}) async {
    _stopDriftCorrection();
    await _loopWrap;
    if (locked) {
      for (final s in Stage.values) {
        if (player(s).playing) await player(s).pause();
      }
      await _stepAndSettle(Stage.a, forward);
      await _alignB();
    } else {
      final pl = player(_activeStage);
      if (pl.playing) await pl.pause();
      await _stepAndSettle(_activeStage, forward);
    }
    _notify();
  }

  Future<void> _stepAndSettle(Stage s, bool forward) async {
    final pl = player(s), before = player(s).position;
    final moved = pl.changes.firstWhere((_) => pl.position != before);
    await pl.stepFrame(forward: forward);
    await moved.timeout(const Duration(milliseconds: 300), onTimeout: () {});
  }

  Future<void> toggleMirrorB() => _commit(
    _project.copyWith(
      workspace: _project.workspace.copyWith(mirrorB: !mirrorB),
    ),
  );

  /// Reverse the sync offset with the pair; preserve linked playback.
  Future<void> swapStages() async {
    await _pauseAll();
    final a = _stageClipId(Stage.a), b = _stageClipId(Stage.b);
    final old = sync;
    _loop = null;
    final posA = player(Stage.a).position, posB = player(Stage.b).position;
    final rels = [
      for (final r in _project.syncRelationships)
        if (old == null || !r.pairs(a, b)) r,
      if (old != null && a != null && b != null)
        SyncRelationship(
          clipAId: b,
          clipBId: a,
          offsetMs: -old.offsetMs,
          createdAt: old.createdAt,
        ),
    ];
    final ws = _project.workspace.copyWith(
      stageAClipId: () => b,
      stageBClipId: () => a,
    );
    await _commit(_project.copyWith(syncRelationships: rels, workspace: ws));
    await _reopenStages(seekA: posB, seekB: posA);
  }

  Future<void> annotate(String text) async {
    final clip = clipOn(_activeStage);
    if (clip == null || text.trim().isEmpty) return;
    await _commit(
      _project.copyWith(
        annotations: [
          ..._project.annotations,
          Annotation(
            annotationId: _uuid.v4(),
            clipId: clip.clipId,
            timeMs: displayedPosition(_activeStage).inMilliseconds,
            text: text.trim(),
            createdAt: _clock(),
          ),
        ],
      ),
    );
  }

  void selectAttribute(String attribute) {
    if (!_attributes.contains(attribute)) _attributes.add(attribute);
    _activeAttribute = attribute;
    _notify();
  }

  Future<void> mark(MarkLabel label, {MarkAuthor author = MarkAuthor.athlete}) {
    final previous = _pendingInputs;
    final work = _mark(label, author: author);
    _pendingInputs = Future.wait<void>([previous, work])
        .then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return work;
  }

  Future<void> _mark(
    MarkLabel label, {
    MarkAuthor author = MarkAuthor.athlete,
  }) async {
    final clip = clipOn(_activeStage), attribute = _activeAttribute;
    if (clip == null || attribute == null) return;
    final timeMs = displayedPosition(_activeStage).inMilliseconds;
    final markedPack = packId, markedEvent = eventId;
    final createdAt = _clock();
    String? hash;
    try {
      if (File(clip.path).existsSync()) hash = await sourceHash(clip.path);
    } catch (_) {
      /* Retain locally without inventing provenance. */
    }
    if (_disposed) return;
    await _commit(
      _project.copyWith(
        marks: [
          ..._project.marks,
          Mark(
            markId: _uuid.v4(),
            clipId: clip.clipId,
            timeMs: timeMs,
            packId: markedPack,
            eventId: markedEvent,
            sourceSha256: hash,
            attribute: attribute,
            label: label,
            author: author,
            createdAt: createdAt,
          ),
        ],
      ),
    );
  }

  Future<void> undo() async {
    await _pendingInputs;
    if (_undo.isEmpty) return;
    final before = _project, restored = _undo.removeLast().snapshot;
    _project = restored.copyWith(
      workspace: restored.workspace.copyWith(
        playbackRate: before.workspace.playbackRate,
        locked: before.workspace.locked && restored.activeSync != null,
      ),
    );
    _notify();
    await _persist(_project, ++_revision);
    final stagesChanged =
        before.workspace.stageAClipId != _project.workspace.stageAClipId ||
        before.workspace.stageBClipId != _project.workspace.stageBClipId;
    if (stagesChanged) {
      _loop = null;
      await _pauseAll();
      await _reopenStages();
    } else if (!locked) {
      _stopDriftCorrection();
    } else {
      await _alignB();
    }
  }

  Future<void> _openSource(Stage stage, Clip clip) async {
    final before = await _signature(clip);
    await player(stage).open(clip.path);
    final after = await _signature(clip);
    if (before != null && before == after) {
      _signatures[stage] = (clip.clipId, before);
    } else {
      _signatures.remove(stage);
    }
  }

  Future<void> retryUnavailable(Stage stage) async {
    final clip = clipOn(stage);
    if (clip == null || player(stage).hasMedia) return;
    await _openSource(stage, clip);
    await player(stage).setRate(rate);
  }

  Future<void> _reopenStages({Duration? seekA, Duration? seekB}) async {
    for (final (s, seekTo) in [(Stage.a, seekA), (Stage.b, seekB)]) {
      final clip = clipOn(s);
      if (clip == null) {
        await player(s).close();
        _signatures.remove(s);
        continue;
      }
      await _openSource(s, clip);
      await player(s).setRate(rate);
      if (seekTo != null) await player(s).seek(seekTo);
    }
    if (locked) await _alignB(aPosition: seekA);
    _notify();
  }

  Duration _clamp(Stage s, Duration d) {
    final max = player(s).duration;
    if (d < Duration.zero) return Duration.zero;
    if (max > Duration.zero && d > max) return max;
    return d;
  }

  Future<void> _alignB({Duration? aPosition}) async {
    final s = sync;
    if (s == null) return;
    final target =
        (aPosition ?? player(Stage.a).position) +
        Duration(milliseconds: s.offsetMs);
    await player(Stage.b).seek(_clamp(Stage.b, target));
  }

  Future<void> _seekPair(Duration target) async {
    await Future.wait<void>([
      player(Stage.a).seek(target),
      _alignB(aPosition: target),
    ]);
  }

  void _maybeWrapLoop() {
    final loop = activeLoop;
    if (_disposed ||
        _loopWrap != null ||
        loop == null ||
        !_reachedLoopEnd(loop)) {
      return;
    }
    final done = Completer<void>();
    _loopWrap = done.future;
    // A decoder stream may deliver changes synchronously. Leave its callback
    // before seeking or pausing a player that emits on the same stream.
    scheduleMicrotask(() => unawaited(_wrapLoop(loop, done)));
  }

  bool _reachedLoopEnd(DurationRange loop) {
    if (displayedPosition(Stage.a) >= loop.end) return true;
    // An end-of-file notification may precede a position at the exact duration.
    final range = linkedRange;
    return range != null &&
        range.end - loop.end < const Duration(milliseconds: 1) &&
        Stage.values.any((stage) => player(stage).completed);
  }

  Future<void> _wrapLoop(DurationRange loop, Completer<void> done) async {
    try {
      if (_driftTimer == null || _disposed || activeLoop != loop) return;
      await Future.wait<void>([
        for (final s in Stage.values) player(s).pause(),
      ]);
      _bRateNudged = false;
      await player(Stage.b).setRate(rate);
      await _seekPair(loop.start);
      await _settlePair();
      if (_driftTimer != null && !_disposed && locked) {
        await _resumePair(settle: false);
      }
    } catch (error) {
      _stopDriftCorrection();
      debugPrint('Could not restart the review loop: $error');
    } finally {
      _loopWrap = null;
      done.complete();
      _notify();
    }
  }

  Future<void> _settlePair() async {
    final settled = await Future.wait([
      for (final stage in Stage.values) settleFrame(stage),
    ]);
    if (settled.contains(false)) {
      throw StateError('The linked frames did not settle.');
    }
  }

  Future<void> _resumePair({bool settle = true}) async {
    if (settle) await _settlePair();
    await Future.wait<void>([
      for (final stage in Stage.values) player(stage).play(),
    ]);
  }

  void _startDriftCorrection() {
    _driftTimer?.cancel();
    _driftTimer = Timer.periodic(driftCheckInterval, (_) {
      _maybeWrapLoop();
      if (_loopWrap == null) unawaited(correctDrift());
    });
  }

  void _stopDriftCorrection() {
    _driftTimer?.cancel();
    _driftTimer = null;
    if (_bRateNudged) {
      _bRateNudged = false;
      unawaited(player(Stage.b).setRate(rate));
    }
  }

  bool _bRateNudged = false;
  static const hardResyncThreshold = Duration(milliseconds: 250);
  static const _catchUpSeconds = 0.5;
  @visibleForTesting
  Future<void> correctDrift() async {
    final s = sync;
    if (!locked || s == null || _loopWrap != null) return;
    final target = _clamp(
      Stage.b,
      player(Stage.a).position + Duration(milliseconds: s.offsetMs),
    );
    final drift = player(Stage.b).position - target;
    final size = drift.abs();
    if (size > hardResyncThreshold) {
      await player(Stage.b).seek(target);
      if (_bRateNudged) {
        _bRateNudged = false;
        await player(Stage.b).setRate(rate);
      }
    } else if (size > driftTolerance) {
      final delta = (drift.inMicroseconds / 1e6 / _catchUpSeconds).clamp(
        -rate * 0.5,
        rate * 0.5,
      );
      _bRateNudged = true;
      await player(Stage.b).setRate(rate - delta);
    } else if (_bRateNudged) {
      _bRateNudged = false;
      await player(Stage.b).setRate(rate);
    }
  }

  @visibleForTesting
  bool get bRateNudged => _bRateNudged;
}
