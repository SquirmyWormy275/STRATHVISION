/// Source-normalized geometry in the decoder's displayed orientation.
class VideoPoint {
  const VideoPoint(this.x, this.y);
  final double x, y;
  bool get valid => x >= 0 && x <= 1 && y >= 0 && y <= 1;

  List<double> toJson() => [x, y];

  static VideoPoint? fromJson(Object? json) {
    if (json is! List || json.length != 2) return null;
    final [x, y] = json;
    if (x is! num || y is! num) return null;
    final point = VideoPoint(x.toDouble(), y.toDouble());
    return point.valid ? point : null;
  }
}

enum DrawingKind {
  line(2),
  arrow(2),
  angle(3);

  const DrawingKind(this.vertices);
  final int vertices;
}

class VisualAnnotation {
  VisualAnnotation({
    required this.annotationId,
    required this.clipId,
    required this.sourceSignature,
    required this.time,
    required this.kind,
    required List<VideoPoint> points,
    this.frameDuration,
  }) : points = List.unmodifiable(points);

  final String annotationId, clipId, sourceSignature;
  final Duration time;
  final DrawingKind kind;
  final List<VideoPoint> points;

  /// Estimated cadence, when the decoder reports it. Timestamp is authoritative.
  final Duration? frameDuration;

  bool appliesAt(Duration position) =>
      (position - time).abs() <=
      ((frameDuration ?? const Duration(milliseconds: 2)) ~/ 2);

  Map<String, Object?> toJson() => {
    'annotation_id': annotationId,
    'clip_id': clipId,
    'source_signature': sourceSignature,
    'time_us': time.inMicroseconds,
    if (frameDuration != null)
      'frame_duration_us': frameDuration!.inMicroseconds,
    'kind': kind.name,
    'points': points.map((p) => p.toJson()).toList(),
  };

  static VisualAnnotation? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['annotation_id'],
        clip = json['clip_id'],
        source = json['source_signature'],
        time = json['time_us'],
        cadence = json['frame_duration_us'],
        kind = DrawingKind.values
            .where((k) => k.name == json['kind'])
            .firstOrNull,
        vertices = json['points'];
    if (id is! String ||
        clip is! String ||
        source is! String ||
        time is! int ||
        time < 0 ||
        kind == null ||
        vertices is! List ||
        vertices.length != kind.vertices) {
      return null;
    }
    final points = vertices
        .map(VideoPoint.fromJson)
        .whereType<VideoPoint>()
        .toList();
    if (points.length != kind.vertices) return null;
    return VisualAnnotation(
      annotationId: id,
      clipId: clip,
      sourceSignature: source,
      time: Duration(microseconds: time),
      kind: kind,
      points: points,
      frameDuration: cadence is int && cadence > 0
          ? Duration(microseconds: cadence)
          : null,
    );
  }
}

class ReviewView {
  const ReviewView({this.scale = 1, this.panX = 0, this.panY = 0});
  final double scale, panX, panY;
  static const maxScale = 8.0;

  /// Pan is expressed as displacement in units of fitted video width/height.
  factory ReviewView.bounded(double scale, double panX, double panY) {
    final zoom = scale.clamp(1.0, maxScale);
    final limit = (zoom - 1) / 2;
    return ReviewView(
      scale: zoom,
      panX: panX.clamp(-limit, limit),
      panY: panY.clamp(-limit, limit),
    );
  }
}

class SourceView {
  const SourceView(this.signature, this.view);
  final String signature;
  final ReviewView view;

  Map<String, Object?> toJson() => {
    'source_signature': signature,
    'scale': view.scale,
    'pan_x': view.panX,
    'pan_y': view.panY,
  };

  static SourceView? fromJson(Object? json) {
    if (json is! Map) return null;
    final signature = json['source_signature'],
        scale = json['scale'],
        x = json['pan_x'],
        y = json['pan_y'];
    if (signature is! String ||
        scale is! num ||
        x is! num ||
        y is! num ||
        !scale.isFinite ||
        !x.isFinite ||
        !y.isFinite) {
      return null;
    }
    return SourceView(
      signature,
      ReviewView.bounded(scale.toDouble(), x.toDouble(), y.toDouble()),
    );
  }
}

class DurationRange {
  const DurationRange(this.start, this.end);
  final Duration start, end;

  bool contains(Duration time) => time >= start && time < end;
}

/// A loop is valid for one ordered pair of source revisions and one alignment.
class ReviewLoop extends DurationRange {
  const ReviewLoop(
    super.start,
    super.end, {
    required this.clipAId,
    required this.clipBId,
    required this.signatureA,
    required this.signatureB,
    required this.offsetMs,
  });

  final String clipAId, clipBId, signatureA, signatureB;
  final int offsetMs;

  Map<String, Object?> toJson() => {
    'start_ms': start.inMilliseconds,
    'end_ms': end.inMilliseconds,
    'clip_a_id': clipAId,
    'clip_b_id': clipBId,
    'signature_a': signatureA,
    'signature_b': signatureB,
    'offset_ms': offsetMs,
  };

  static ReviewLoop? fromJson(Object? json) {
    if (json is! Map) return null;
    final start = json['start_ms'],
        end = json['end_ms'],
        a = json['clip_a_id'],
        b = json['clip_b_id'],
        signatureA = json['signature_a'],
        signatureB = json['signature_b'],
        offset = json['offset_ms'];
    if (start is! int ||
        end is! int ||
        start < 0 ||
        end <= start ||
        a is! String ||
        b is! String ||
        signatureA is! String ||
        signatureB is! String ||
        offset is! int) {
      return null;
    }
    return ReviewLoop(
      Duration(milliseconds: start),
      Duration(milliseconds: end),
      clipAId: a,
      clipBId: b,
      signatureA: signatureA,
      signatureB: signatureB,
      offsetMs: offset,
    );
  }
}
