import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;

import '../packs/placeholder_pack.dart';
import '../design/sv_theme.dart';
import '../workspace/project.dart' show Mark, MarkLabel;
import '../workspace/workspace_controller.dart';

String formatTime(Duration d) {
  final sign = d.isNegative ? '−' : '';
  d = d.abs();
  return '$sign${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}.'
      '${((d.inMilliseconds % 1000) ~/ 10).toString().padLeft(2, '0')}';
}

String formatOffset(int ms) =>
    '${ms < 0 ? '−' : '+'}${(ms.abs() / 1000).toStringAsFixed(2)} s';

String stageName(Stage stage) => stage == Stage.a ? 'Reference' : 'Subject';

class SyncStatusPill extends StatelessWidget {
  const SyncStatusPill({super.key, required this.controller});
  final WorkspaceController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller, sync = c.sync;
    return Text(
      sync == null
          ? (c.hasBothClips ? 'Not linked' : 'Single view')
          : '${c.locked ? 'Linked' : 'Independent'} · B ${formatOffset(sync.offsetMs)}',
      key: const Key('sync-status'),
      style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
    );
  }
}

class StagePanel extends StatelessWidget {
  const StagePanel({
    super.key,
    required this.controller,
    required this.stage,
    required this.onLoad,
    required this.onSelect,
    required this.video,
    this.onInspect,
    required this.hidden,
    required this.navigationInset,
  });

  final WorkspaceController controller;
  final Stage stage;
  final VoidCallback onLoad, onSelect;
  final VoidCallback? onInspect;
  final Widget video;
  final bool hidden;
  final double navigationInset;

  @override
  Widget build(BuildContext context) {
    final c = controller, scheme = Theme.of(context).colorScheme;
    final clip = c.clipOn(stage), player = c.player(stage);
    final active = c.activeStage == stage && clip != null;
    final label = stageName(stage);
    if (clip == null) {
      return ColoredBox(
        color: scheme.surfaceContainerHighest,
        child: Center(
          child: FilledButton.icon(
            key: Key('load-${stage.name.toUpperCase()}'),
            onPressed: onLoad,
            icon: const Icon(Icons.add),
            label: const Text('Add a clip'),
          ),
        ),
      );
    }
    return Semantics(
      button: true,
      selected: active,
      label: '$label video',
      hint: onInspect == null
          ? 'Select stage'
          : 'Select stage. Double-tap the picture to inspect it.',
      onTap: onSelect,
      customSemanticsActions: {
        const CustomSemanticsAction(label: 'Toggle single clip inspection'):
            ?onInspect,
      },
      child: FocusableActionDetector(
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => onSelect(),
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: onSelect,
          onDoubleTap: onInspect,
          child: ColoredBox(
            color: SvColors.graphite,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (player.hasMedia)
                  video
                else
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: TextButton(
                        onPressed: onLoad,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Source unavailable · Replace clip'),
                      ),
                    ),
                  ),
                IgnorePointer(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: BoxDecoration(
                      border: Border.all(
                        width: 2,
                        color: active && !hidden
                            ? scheme.primary
                            : Colors.transparent,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: navigationInset,
                  left: 8,
                  right: 8,
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      excluding: hidden,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: hidden ? 0 : 1,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: const Color(0xEB151A21),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 5,
                                horizontal: 9,
                              ),
                              child: Text(
                                '$label · ${clip.displayName}',
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class StageDivider extends StatelessWidget {
  const StageDivider({
    super.key,
    required this.hidden,
    required this.fraction,
    required this.onDrag,
    required this.onEnd,
    required this.onAdjust,
  });

  final bool hidden;
  final double fraction;
  final ValueChanged<double> onDrag, onAdjust;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    String describe(double value) =>
        '${(value * 100).round()} percent reference';
    return Semantics(
      label: 'Reference and subject divider',
      value: describe(fraction),
      increasedValue: fraction < .8
          ? describe((fraction + .05).clamp(.2, .8))
          : null,
      decreasedValue: fraction > .2
          ? describe((fraction - .05).clamp(.2, .8))
          : null,
      onIncrease: fraction < .8 ? () => onAdjust(.05) : null,
      onDecrease: fraction > .2 ? () => onAdjust(-.05) : null,
      child: FocusableActionDetector(
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.arrowUp): _DividerIntent(-.05),
          SingleActivator(LogicalKeyboardKey.arrowDown): _DividerIntent(.05),
        },
        actions: {
          _DividerIntent: CallbackAction<_DividerIntent>(
            onInvoke: (intent) => onAdjust(intent.delta),
          ),
        },
        child: MouseRegion(
          cursor: SystemMouseCursors.resizeRow,
          child: GestureDetector(
            key: const Key('stage-divider'),
            behavior: HitTestBehavior.opaque,
            onVerticalDragUpdate: (event) => onDrag(event.delta.dy),
            onVerticalDragEnd: (_) => onEnd(),
            onVerticalDragCancel: onEnd,
            child: Center(
              child: AnimatedOpacity(
                opacity: hidden ? 0 : 1,
                duration: const Duration(milliseconds: 180),
                child: Container(
                  height: 10,
                  width: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFFB0BAC9),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: const Color(0xFF151A21),
                      width: 2.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DividerIntent extends Intent {
  const _DividerIntent(this.delta);
  final double delta;
}

class Timeline extends StatelessWidget {
  const Timeline({
    super.key,
    required this.label,
    required this.position,
    required this.duration,
    required this.marks,
    required this.onScrub,
    this.showLabel = true,
    this.start = Duration.zero,
    this.secondaryPosition,
    this.secondaryMarks = const [],
    this.secondaryOffset = Duration.zero,
  });

  final String label;
  final Duration position, duration, start;
  final Duration? secondaryPosition;
  final List<Mark> marks, secondaryMarks;
  final Duration secondaryOffset;
  final bool showLabel;
  final ValueChanged<Duration> onScrub;

  @override
  Widget build(BuildContext context) {
    final total = (duration - start).inMilliseconds;
    final value = total <= 0
        ? 0.0
        : ((position - start).inMilliseconds / total).clamp(0.0, 1.0);
    final track = Semantics(
      label: '$label scrubber',
      child: SizedBox(
        height: 48,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _TimelineCues(
                start: start,
                end: duration,
                secondaryPosition: secondaryPosition,
                marks: marks,
                secondaryMarks: secondaryMarks,
                secondaryOffset: secondaryOffset,
              ),
            ),
            Slider(
              value: value,
              semanticFormatterCallback: (v) => formatTime(
                start + Duration(milliseconds: (v * total).round()),
              ),
              onChanged: total <= 0
                  ? null
                  : (v) => onScrub(
                      start + Duration(milliseconds: (v * total).round()),
                    ),
            ),
          ],
        ),
      ),
    );
    return Row(
      children: [
        if (showLabel)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text(
              '${label == 'Reference' ? 'A' : 'B'} ${formatTime(position)}',
              style: const TextStyle(
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        Expanded(child: track),
      ],
    );
  }
}

class _TimelineCues extends CustomPainter {
  _TimelineCues({
    required this.start,
    required this.end,
    required this.secondaryPosition,
    required this.marks,
    required this.secondaryMarks,
    required this.secondaryOffset,
  });

  final Duration start, end, secondaryOffset;
  final Duration? secondaryPosition;
  final List<Mark> marks, secondaryMarks;

  @override
  void paint(Canvas canvas, Size size) {
    final span = (end - start).inMilliseconds;
    if (span <= 0 || size.width <= 48) return;
    double x(Duration position) =>
        24 +
        (size.width - 48) *
            ((position - start).inMilliseconds / span).clamp(0, 1);
    final paint = Paint()
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    if (secondaryPosition case final position?) {
      paint.color = const Color(0xFFFFCF8F);
      final marker = x(position);
      canvas.drawPath(
        Path()
          ..moveTo(marker, 30)
          ..lineTo(marker + 5, 36)
          ..lineTo(marker - 5, 36)
          ..close(),
        paint,
      );
    }
    void ticks(List<Mark> source, Duration offset, double y) {
      for (final mark in source) {
        final position = Duration(milliseconds: mark.timeMs) - offset;
        if (position < start || position > end) continue;
        final marker = x(position);
        paint.color = mark.label == MarkLabel.green
            ? SvColors.good
            : SvColors.needsWork;
        if (mark.label == MarkLabel.green) {
          canvas.drawLine(Offset(marker - 3, y), Offset(marker, y + 3), paint);
          canvas.drawLine(
            Offset(marker, y + 3),
            Offset(marker + 4, y - 3),
            paint,
          );
        } else {
          canvas.drawLine(
            Offset(marker - 3, y - 3),
            Offset(marker + 3, y + 3),
            paint,
          );
          canvas.drawLine(
            Offset(marker - 3, y + 3),
            Offset(marker + 3, y - 3),
            paint,
          );
        }
      }
    }

    ticks(marks, Duration.zero, 10);
    ticks(secondaryMarks, secondaryOffset, 42);
  }

  @override
  bool shouldRepaint(_TimelineCues old) =>
      old.start != start ||
      old.end != end ||
      old.secondaryPosition != secondaryPosition ||
      old.marks != marks ||
      old.secondaryMarks != secondaryMarks ||
      old.secondaryOffset != secondaryOffset;
}

const playbackRates = [0.1, 0.25, 0.5, 1.0];

/// Explicit human judgments, never model grades or start/contact markers.
class MarkBar extends StatelessWidget {
  const MarkBar({
    super.key,
    required this.controller,
    required this.pack,
    this.onMark,
    this.enabled = true,
  });
  final WorkspaceController controller;
  final PackInfo pack;
  final Future<void> Function(MarkLabel)? onMark;
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    final c = controller;
    final extra = pack.moreAttributes
        .where((a) => !c.attributes.contains(a))
        .toList();
    Widget mark(
      String key,
      String label,
      IconData icon,
      Color color,
      MarkLabel value,
    ) => FilledButton.icon(
      key: Key(key),
      onPressed: enabled && c.activeAttribute != null
          ? () {
              if (onMark != null) {
                onMark!(value);
              } else {
                c.mark(value);
              }
            }
          : null,
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: const Size(140, 56),
      ),
      icon: Icon(icon),
      label: Text(label),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final attribute in c.attributes)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('attr-$attribute'),
                      label: Text(attribute),
                      selected: c.activeAttribute == attribute,
                      showCheckmark: false,
                      selectedColor: SvColors.cobalt,
                      labelStyle: TextStyle(
                        color: c.activeAttribute == attribute
                            ? SvColors.white
                            : Theme.of(context).colorScheme.onSurface,
                      ),
                      onSelected: enabled
                          ? (_) => c.selectAttribute(attribute)
                          : null,
                    ),
                  ),
                if (extra.isNotEmpty)
                  PopupMenuButton<String>(
                    key: const Key('attr-add'),
                    tooltip: 'Add attribute',
                    enabled: enabled,
                    onSelected: c.selectAttribute,
                    icon: const Icon(Icons.add),
                    itemBuilder: (_) => [
                      for (final attr in extra)
                        PopupMenuItem(value: attr, child: Text(attr)),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 12,
            runSpacing: 8,
            children: [
              mark(
                'mark-green',
                'Good',
                Icons.check,
                SvColors.good,
                MarkLabel.green,
              ),
              mark(
                'mark-red',
                'Needs work',
                Icons.close,
                SvColors.needsWork,
                MarkLabel.red,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AnnotationDialog extends StatefulWidget {
  const AnnotationDialog({super.key});
  @override
  State<AnnotationDialog> createState() => _AnnotationDialogState();
}

class _AnnotationDialogState extends State<AnnotationDialog> {
  final _text = TextEditingController();
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Note at this moment'),
    content: TextField(
      key: const Key('annotation-text'),
      controller: _text,
      autofocus: true,
      maxLines: 3,
      minLines: 1,
      onSubmitted: (v) => Navigator.pop(context, v),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const Key('annotation-save'),
        onPressed: () => Navigator.pop(context, _text.text),
        child: const Text('Save'),
      ),
    ],
  );
}
