import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../workspace/review_geometry.dart';
import '../workspace/workspace_controller.dart';

enum ReviewTool {
  zoom(),
  line(DrawingKind.line),
  arrow(DrawingKind.arrow),
  angle(DrawingKind.angle);

  const ReviewTool([this.kind]);
  final DrawingKind? kind;
}

typedef ReviewOperation = void Function(Future<void> Function());

class ReviewTools extends StatelessWidget {
  const ReviewTools({
    super.key,
    required this.controller,
    required this.tool,
    required this.showDrawing,
    required this.onToolChanged,
    required this.run,
  });

  final WorkspaceController controller;
  final ReviewTool? tool;
  final bool showDrawing;
  final ValueChanged<ReviewTool?> onToolChanged;
  final ReviewOperation run;

  void _select(ReviewTool next) {
    if (tool == next) {
      onToolChanged(null);
    } else if (next.kind != null && controller.playing) {
      run(() async {
        await controller.pause();
        onToolChanged(next);
      });
    } else {
      onToolChanged(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stage = controller.activeStage;
    final stageLoaded = controller.player(stage).hasMedia;

    void zoomBy(double factor) {
      final current = controller.viewFor(stage);
      run(
        () => controller.setView(
          stage,
          ReviewView.bounded(
            current.scale * factor,
            current.panX,
            current.panY,
          ),
        ),
      );
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (showDrawing) ...[
          IconButton(
            tooltip: 'Draw line',
            isSelected: tool == ReviewTool.line,
            icon: const Icon(Icons.horizontal_rule),
            selectedIcon: const Icon(
              Icons.horizontal_rule,
              color: Colors.amber,
            ),
            onPressed: stageLoaded ? () => _select(ReviewTool.line) : null,
          ),
          IconButton(
            tooltip: 'Draw arrow',
            isSelected: tool == ReviewTool.arrow,
            icon: const Icon(Icons.north_east),
            selectedIcon: const Icon(Icons.north_east, color: Colors.amber),
            onPressed: stageLoaded ? () => _select(ReviewTool.arrow) : null,
          ),
          IconButton(
            tooltip: 'Draw angle',
            isSelected: tool == ReviewTool.angle,
            icon: const Icon(Icons.architecture),
            selectedIcon: const Icon(Icons.architecture, color: Colors.amber),
            onPressed: stageLoaded ? () => _select(ReviewTool.angle) : null,
          ),
          IconButton(
            tooltip: 'Undo drawing',
            icon: const Icon(Icons.undo),
            onPressed: controller.canUndoDrawing(stage)
                ? () => run(() => controller.undoDrawing(stage))
                : null,
          ),
          if (tool?.kind case final kind?)
            Text(
              kind == DrawingKind.angle
                  ? 'Tap the first end, vertex and second end.'
                  : 'Drag or tap two points.',
            ),
        ] else ...[
          IconButton(
            tooltip: 'Zoom and pan',
            isSelected: tool == ReviewTool.zoom,
            icon: const Icon(Icons.pan_tool_outlined),
            selectedIcon: const Icon(Icons.pan_tool, color: Colors.amber),
            onPressed: stageLoaded ? () => _select(ReviewTool.zoom) : null,
          ),
          IconButton(
            tooltip: 'Zoom in',
            icon: const Icon(Icons.zoom_in),
            onPressed: stageLoaded ? () => zoomBy(1.25) : null,
          ),
          IconButton(
            tooltip: 'Zoom out',
            icon: const Icon(Icons.zoom_out),
            onPressed: stageLoaded ? () => zoomBy(0.8) : null,
          ),
          TextButton(
            onPressed: stageLoaded
                ? () => run(() => controller.resetView(stage))
                : null,
            child: const Text('Reset view'),
          ),
          if (controller.hasBothClips)
            FilterChip(
              label: const Text('Link zoom'),
              selected: controller.zoomLinked,
              onSelected: controller.setZoomLinked,
            ),
        ],
      ],
    );
  }
}

/// Uses the same fitted source rectangle for rendering and hit testing.
class ReviewVideoProjection {
  ReviewVideoProjection(
    Size stage,
    double aspect,
    ReviewView view, {
    required this.mirror,
  }) : base = Alignment.center.inscribe(
         applyBoxFit(BoxFit.contain, Size(aspect, 1), stage).destination,
         Offset.zero & stage,
       ) {
    final center =
        base.center + Offset(view.panX * base.width, view.panY * base.height);
    image = Rect.fromCenter(
      center: center,
      width: base.width * view.scale,
      height: base.height * view.scale,
    );
  }

  final bool mirror;
  final Rect base;
  late final Rect image;

  Offset toStage(VideoPoint source) => Offset(
    image.left + (mirror ? 1 - source.x : source.x) * image.width,
    image.top + source.y * image.height,
  );

  VideoPoint? toSource(Offset stage, {bool clamp = false}) {
    if (image.isEmpty) return null;
    final x = ((stage.dx - image.left) / image.width);
    final y = ((stage.dy - image.top) / image.height);
    final point = VideoPoint(mirror ? 1 - x : x, y);
    if (point.valid) return point;
    if (!clamp) return null;
    return VideoPoint(point.x.clamp(0, 1), point.y.clamp(0, 1));
  }
}

class ReviewStageVideo extends StatefulWidget {
  const ReviewStageVideo({
    super.key,
    required this.controller,
    required this.stage,
    required this.tool,
    required this.onSelected,
    required this.run,
  });

  final WorkspaceController controller;
  final Stage stage;
  final ReviewTool? tool;
  final VoidCallback onSelected;
  final ReviewOperation run;

  @override
  State<ReviewStageVideo> createState() => _ReviewStageVideoState();
}

class _ReviewStageVideoState extends State<ReviewStageVideo> {
  String? _clipId;
  Duration? _time;
  final _points = <VideoPoint>[];
  VideoPoint? _cursor;
  bool _panDrawing = false;
  ReviewView? _preview, _gestureStart;
  Offset? _gestureFocus, _pointerDown;
  double? _pendingZoom;

  @override
  void didUpdateWidget(ReviewStageVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tool != widget.tool) {
      _discardDrawing();
      _preview = null;
      _gestureStart = null;
    }
  }

  void _discardDrawing() {
    _clipId = null;
    _time = null;
    _points.clear();
    _cursor = null;
    _panDrawing = false;
  }

  bool get _stillOnFrame =>
      !widget.controller.playing &&
      _clipId == widget.controller.clipOn(widget.stage)?.clipId &&
      _time == widget.controller.displayedPosition(widget.stage);

  bool _startDrawing(VideoPoint? point) {
    if (point == null || widget.controller.playing) return false;
    final c = widget.controller;
    final clipId = c.clipOn(widget.stage)?.clipId;
    if (clipId == null) return false;
    widget.onSelected();
    if (!_stillOnFrame) _discardDrawing();
    _clipId = clipId;
    _time = c.displayedPosition(widget.stage);
    return true;
  }

  void _addPoint(VideoPoint? point) {
    if (!_startDrawing(point)) return;
    final kind = widget.tool!.kind!;
    _points.add(point!);
    if (_points.length < kind.vertices) {
      setState(() {});
      return;
    }
    final clipId = _clipId!,
        time = _time!,
        points = List<VideoPoint>.of(_points);
    setState(_discardDrawing);
    // Ignore strokes with coincident adjacent vertices.
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      if ((a.x - b.x).abs() < .001 && (a.y - b.y).abs() < .001) return;
    }
    widget.run(
      () => widget.controller.draw(
        widget.stage,
        kind,
        points,
        clipId: clipId,
        time: time,
      ),
    );
  }

  void _updateFraming(ScaleUpdateDetails details, Rect fitted) {
    final start = _gestureStart, focus = _gestureFocus;
    if (start == null || focus == null || fitted.isEmpty) return;
    final scale = (start.scale * details.scale).clamp(1.0, ReviewView.maxScale);
    final relativeScale = scale / start.scale;
    final startCenter =
        fitted.center +
        Offset(start.panX * fitted.width, start.panY * fitted.height);
    final center =
        details.localFocalPoint + (startCenter - focus) * relativeScale;
    final pan = center - fitted.center;
    setState(
      () => _preview = ReviewView.bounded(
        scale,
        pan.dx / fitted.width,
        pan.dy / fitted.height,
      ),
    );
  }

  void _commitFraming() {
    final preview = _preview;
    _gestureStart = null;
    _gestureFocus = null;
    if (preview == null) return;
    setState(() => _preview = null);
    widget.run(() => widget.controller.setView(widget.stage, preview));
  }

  void _wheelZoom(Offset at, double factor, ReviewVideoProjection projection) {
    final current = widget.controller.viewFor(widget.stage);
    final scale = (current.scale * factor).clamp(1.0, ReviewView.maxScale);
    if (_pendingZoom == scale) return;
    final base = projection.base;
    final center =
        at + (projection.image.center - at) * (scale / current.scale);
    final pan = center - base.center;
    widget.onSelected();
    _pendingZoom = scale;
    widget.run(() async {
      try {
        await widget.controller.setView(
          widget.stage,
          ReviewView.bounded(scale, pan.dx / base.width, pan.dy / base.height),
        );
      } finally {
        _pendingZoom = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller, stage = widget.stage;
    final player = c.player(stage);
    final mirror = stage == Stage.b && c.mirrorB;
    final aspect = player.videoAspectRatio;
    if (aspect == null || !aspect.isFinite || aspect <= 0) {
      return player.view(mirror: mirror);
    }
    final drawing = widget.tool?.kind;
    final framing = widget.tool == ReviewTool.zoom;
    final draggingMark = drawing != null && drawing != DrawingKind.angle;
    final view = _preview ?? c.viewFor(stage);
    return LayoutBuilder(
      builder: (context, constraints) {
        final projection = ReviewVideoProjection(
          constraints.biggest,
          aspect,
          view,
          mirror: mirror,
        );
        final video = Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fromRect(
              rect: projection.image,
              child: player.view(mirror: mirror),
            ),
            if (c.project.visualAnnotations.isNotEmpty || drawing != null)
              IgnorePointer(
                child: CustomPaint(
                  painter: _DrawingPainter(
                    projection: projection,
                    drawings: c.drawingsFor(stage),
                    draft: _stillOnFrame ? [..._points, ?_cursor] : const [],
                    kind: drawing,
                  ),
                ),
              ),
          ],
        );
        if (framing) {
          return Listener(
            onPointerDown: (event) => _pointerDown = event.localPosition,
            onPointerUp: (_) => _pointerDown = null,
            onPointerCancel: (_) => _pointerDown = null,
            onPointerSignal: (event) {
              if (event is PointerScrollEvent) {
                GestureBinding.instance.pointerSignalResolver.register(event, (
                  _,
                ) {
                  final factor = event.scrollDelta.dy < 0 ? 1.15 : 1 / 1.15;
                  _wheelZoom(event.localPosition, factor, projection);
                });
              }
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onScaleStart: (details) {
                widget.onSelected();
                _gestureFocus = details.pointerCount == 1
                    ? _pointerDown ?? details.localFocalPoint
                    : details.localFocalPoint;
                _gestureStart = view;
              },
              onScaleUpdate: (details) =>
                  _updateFraming(details, projection.base),
              onScaleEnd: (_) => _commitFraming(),
              child: video,
            ),
          );
        }
        if (drawing == null) return video;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onTapUp: (details) =>
              _addPoint(projection.toSource(details.localPosition)),
          onPanStart: draggingMark
              ? (details) {
                  final p = projection.toSource(details.localPosition);
                  if (!_startDrawing(p)) return;
                  setState(() {
                    _panDrawing = true;
                    _points
                      ..clear()
                      ..add(p!);
                  });
                }
              : null,
          onPanUpdate: draggingMark
              ? (details) {
                  if (!_panDrawing || !_stillOnFrame) return;
                  setState(
                    () => _cursor = projection.toSource(
                      details.localPosition,
                      clamp: true,
                    ),
                  );
                }
              : null,
          onPanEnd: draggingMark
              ? (_) {
                  if (!_panDrawing) return;
                  _panDrawing = false;
                  final end = _cursor;
                  _cursor = null;
                  if (_points.isNotEmpty && _stillOnFrame && end != null) {
                    _addPoint(end);
                  } else {
                    setState(_discardDrawing);
                  }
                }
              : null,
          onPanCancel: draggingMark
              ? () {
                  if (_panDrawing) setState(_discardDrawing);
                }
              : null,
          child: video,
        );
      },
    );
  }
}

class _DrawingPainter extends CustomPainter {
  const _DrawingPainter({
    required this.projection,
    required this.drawings,
    required this.draft,
    required this.kind,
  });

  final ReviewVideoProjection projection;
  final List<VisualAnnotation> drawings;
  final List<VideoPoint> draft;
  final DrawingKind? kind;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(projection.image);
    for (final drawing in drawings) {
      _shape(canvas, drawing.points, drawing.kind, const Color(0xFFFFE072));
    }
    if (draft.isNotEmpty && kind != null) {
      _shape(canvas, draft, kind!, Colors.white);
    }
    canvas.restore();
  }

  void _shape(
    Canvas canvas,
    List<VideoPoint> points,
    DrawingKind kind,
    Color color,
  ) {
    final vertices = points.map(projection.toStage).toList();
    final path = Path()..moveTo(vertices.first.dx, vertices.first.dy);
    for (final vertex in vertices.skip(1)) {
      path.lineTo(vertex.dx, vertex.dy);
    }
    if (kind == DrawingKind.arrow && vertices.length == 2) {
      final tip = vertices.last;
      final shaft = tip - vertices.first;
      final headSize = math.min(shaft.distance / 2, 14.0);
      for (final angle in [-math.pi / 6, math.pi / 6]) {
        final direction = shaft.direction + math.pi + angle;
        final end = tip + Offset.fromDirection(direction, headSize);
        path
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(end.dx, end.dy);
      }
    }
    if (kind == DrawingKind.angle && vertices.length == 3) {
      final vertex = vertices[1];
      final first = vertices.first - vertex, last = vertices.last - vertex;
      final radius = math.min(
        22.0,
        math.min(first.distance, last.distance) / 2,
      );
      final sweep = math.atan2(
        first.dx * last.dy - first.dy * last.dx,
        first.dx * last.dx + first.dy * last.dy,
      );
      path.addArc(
        Rect.fromCircle(center: vertex, radius: radius),
        first.direction,
        sweep,
      );
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 5
      ..color = const Color(0xE0000000);
    canvas.drawPath(path, paint);
    for (final point in vertices) {
      canvas.drawCircle(point, 2.5, paint);
    }
    paint
      ..strokeWidth = 2.5
      ..color = color;
    canvas.drawPath(path, paint);
    for (final point in vertices) {
      canvas.drawCircle(point, 2.5, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DrawingPainter oldDelegate) =>
      oldDelegate.projection.image != projection.image ||
      oldDelegate.projection.mirror != projection.mirror ||
      oldDelegate.kind != kind ||
      oldDelegate.drawings.isNotEmpty ||
      drawings.isNotEmpty ||
      oldDelegate.draft.isNotEmpty ||
      draft.isNotEmpty;
}
