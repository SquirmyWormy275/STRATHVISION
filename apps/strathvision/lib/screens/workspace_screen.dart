import 'dart:async';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../analysis/analysis_controller.dart';
import '../media/picked_video.dart';
import '../packs/placeholder_pack.dart';
import '../workspace/project.dart';
import '../workspace/workspace_controller.dart';
import 'analysis_panel.dart';
import 'review_tools.dart';
import 'workspace_widgets.dart';

typedef ClipPathPicker = Future<String?> Function();
Future<String?> pickClipFile() async {
  final path = (await FilePicker.pickFile(
    dialogTitle: 'Choose a clip',
    type: FileType.video,
  ))?.path;
  return path == null ? null : retainPickedVideo(path);
}

/// Review is complete with one clip. Player ownership never depends on layout.
class WorkspaceScreen extends StatefulWidget {
  WorkspaceScreen({
    super.key,
    required this.controller,
    this.pickClip = pickClipFile,
    PackInfo? pack,
    this.analysis,
    this.eventConfirmed = true,
    this.onChooseEvent,
    this.onClose,
    this.notice,
  }) : pack = pack ?? placeholderPack;
  final WorkspaceController controller;
  final AnalysisController? analysis;
  final ClipPathPicker pickClip;
  final PackInfo pack;
  final bool eventConfirmed;
  final Future<void> Function()? onChooseEvent, onClose;
  final String? notice;
  @override
  State<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends State<WorkspaceScreen> {
  WorkspaceController get c => widget.controller;
  AnalysisController? get a => widget.analysis;
  final _focus = FocusNode(debugLabel: 'review');
  static const _dividerHeight = 2.0;
  static final _chromeTheme = ThemeData(
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFFAAC7FF),
      brightness: Brightness.dark,
    ),
  );
  bool _modal = false, _busy = false;
  String? _error;
  bool _chromeHidden = false, _wasPlaying = false, _keyboardFocus = false;
  bool _marking = false, _drawing = false, _loopEditing = false;
  bool _aligning = false, _fineOffset = false;
  Stage? _inspection;
  Stage _alignmentStage = Stage.a;
  ReviewTool? _tool;
  Timer? _watchTimer;
  double? _splitPreview;
  RangeValues? _loopPreview;

  bool get _watching =>
      c.playing &&
      !c.controlsPinned &&
      !_busy &&
      !_modal &&
      !_fineOffset &&
      !_keyboardFocus &&
      !_aligning &&
      !_marking &&
      !_drawing &&
      !_loopEditing &&
      _tool == null &&
      a?.panelOpen != true;

  @override
  void initState() {
    super.initState();
    c.addListener(_playbackChanged);
    _scheduleWatch();
  }

  @override
  void didUpdateWidget(WorkspaceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != c) {
      oldWidget.controller.removeListener(_playbackChanged);
      c.addListener(_playbackChanged);
      _playbackChanged();
    }
  }

  void _playbackChanged() {
    if (c.playing == _wasPlaying) return;
    _wasPlaying = c.playing;
    if (c.playing) {
      _scheduleWatch();
    } else {
      _reveal();
    }
  }

  void _scheduleWatch() {
    _watchTimer?.cancel();
    if (!_watching) return;
    _watchTimer = Timer(const Duration(seconds: 2), () {
      if (mounted && _watching) setState(() => _chromeHidden = true);
    });
  }

  void _reveal() {
    if (_chromeHidden) setState(() => _chromeHidden = false);
    _scheduleWatch();
  }

  (Stage, Duration)? _pendingScrub;
  Future<void>? _seeking;
  @override
  void dispose() {
    c.removeListener(_playbackChanged);
    _watchTimer?.cancel();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    _reveal();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _seeking;
      await action();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'That action could not finish. Original videos are unchanged. Retry or use Undo.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _scheduleWatch();
      }
    }
  }

  void _scrub(Stage stage, Duration position) {
    _reveal();
    _pendingScrub = (stage, position);
    _seeking ??= _drainScrubs();
  }

  Future<void> _drainScrubs() async {
    try {
      await c.pause();
      while (_pendingScrub != null && mounted) {
        final next = _pendingScrub!;
        _pendingScrub = null;
        await c.scrub(next.$1, next.$2);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not seek to that frame. Try frame stepping.',
        );
      }
    } finally {
      _seeking = null;
    }
  }

  Future<void> _load(Stage stage) => _run(() async {
    _modal = true;
    try {
      final path = await widget.pickClip();
      if (path != null && mounted) await c.loadClip(stage, path);
    } finally {
      _modal = false;
    }
  });
  Future<void> _mark(MarkLabel label) => _run(() async {
    if (!widget.eventConfirmed) {
      await widget.onChooseEvent?.call();
      return;
    }
    await c.pause();
    if (!await c.settleFrames()) {
      throw StateError('Wait for the displayed frame.');
    }
    await c.mark(label);
  });
  Future<void> _annotate() => _run(() async {
    await c.pause();
    if (!await c.settleFrames()) {
      throw StateError('Wait for the displayed frame.');
    }
    if (!mounted) return;
    _modal = true;
    try {
      final text = await showDialog<String>(
        context: context,
        builder: (_) => const AnnotationDialog(),
      );
      if (text != null && mounted) await c.annotate(text);
    } finally {
      _modal = false;
    }
    if (mounted) _focus.requestFocus();
  });

  /// Inference never holds the transport's short-operation lock.
  Future<void> _requestAnalysis() async {
    final analysis = a;
    if (analysis == null || analysis.running) return;
    _reveal();
    try {
      // An explicit Analyze request must refresh the measurements. A source
      // may have changed since the previous panel was closed; the production
      // runner can still reuse its content-keyed track for unchanged footage.
      await analysis.analyze();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Analysis could not finish. Video review still works.',
        );
      }
    }
  }

  bool get _shortcutsAllowed {
    if (_modal || _busy || ModalRoute.of(context)?.isCurrent != true) {
      return false;
    }
    final focusContext = FocusManager.instance.primaryFocus?.context;
    if (focusContext?.findAncestorWidgetOfExactType<EditableText>() != null ||
        focusContext?.widget is EditableText) {
      return false;
    }
    return true;
  }

  void _shortcut(Future<void> Function() action) {
    if (_shortcutsAllowed) {
      unawaited(_run(action));
    }
  }

  Map<ShortcutActivator, VoidCallback> get _shortcuts => {
    const SingleActivator(LogicalKeyboardKey.space): () =>
        _shortcut(c.togglePlay),
    const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
        _shortcut(() => c.stepFrame(forward: true)),
    const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
        _shortcut(() => c.stepFrame(forward: false)),
    const SingleActivator(LogicalKeyboardKey.keyS): () =>
        _shortcut(c.setSyncPoint),
    const SingleActivator(LogicalKeyboardKey.keyL): () =>
        _shortcut(() => c.setLocked(!c.locked)),
    const SingleActivator(LogicalKeyboardKey.keyM): () =>
        _shortcut(c.toggleMirrorB),
    const SingleActivator(LogicalKeyboardKey.keyG): () {
      if (_shortcutsAllowed) _markShortcut(MarkLabel.green);
    },
    const SingleActivator(LogicalKeyboardKey.keyR): () {
      if (_shortcutsAllowed) _markShortcut(MarkLabel.red);
    },
    const SingleActivator(LogicalKeyboardKey.keyZ, control: true): () =>
        _shortcut(c.undo),
    const SingleActivator(LogicalKeyboardKey.keyZ, meta: true): () =>
        _shortcut(c.undo),
    if (a != null)
      const SingleActivator(LogicalKeyboardKey.keyA): () {
        if (_shortcutsAllowed) unawaited(_requestAnalysis());
      },
  };

  void _markShortcut(MarkLabel label) {
    setState(() => _marking = true);
    unawaited(_mark(label));
  }

  void _inspect(Stage stage) {
    _reveal();
    c.setActiveStage(stage);
    setState(() => _inspection = _inspection == stage ? null : stage);
  }

  Future<void> _startAlignment() => _run(() async {
    await c.pause();
    if (c.locked) await c.setLocked(false);
    if (!mounted) return;
    c.setActiveStage(Stage.a);
    setState(() {
      _inspection = null;
      _marking = false;
      _drawing = false;
      _tool = null;
      _loopEditing = false;
      _fineOffset = false;
      _aligning = true;
      _alignmentStage = Stage.a;
    });
  });

  Future<void> _linkHere() => _run(() async {
    await c.setSyncPoint();
    if (!c.locked) throw StateError('Both clips must be available to link.');
    if (mounted) setState(() => _aligning = false);
  });

  void _showStage(Stage stage) {
    final wasHidden = _chromeHidden;
    _reveal();
    if (!wasHidden && !_aligning) c.setActiveStage(stage);
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: _shortcuts,
    child: Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.tab) {
          _keyboardFocus = true;
          _reveal();
        }
        return KeyEventResult.ignored;
      },
      child: Listener(
        onPointerDown: (_) {
          if (_keyboardFocus) {
            _keyboardFocus = false;
            _scheduleWatch();
          }
        },
        child: ListenableBuilder(
          listenable: Listenable.merge([c, ?a]),
          builder: (context, _) {
            final hidden = _chromeHidden && _watching;
            final analysis = a;
            return Scaffold(
              body: SafeArea(
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final side =
                        bounds.maxWidth >= 760 ||
                        (bounds.maxWidth >= 560 && bounds.maxHeight < 540);
                    final showAnalysis = analysis?.panelOpen == true;
                    final width = showAnalysis && side
                        ? math.min(380.0, bounds.maxWidth * .43)
                        : 0.0;
                    final height = showAnalysis && !side
                        ? math.min(320.0, bounds.maxHeight * .45)
                        : 0.0;
                    return Stack(
                      children: [
                        Positioned.fill(
                          right: width,
                          bottom: height,
                          child: _footage(hidden),
                        ),
                        if (showAnalysis)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            top: side ? 0 : null,
                            left: side ? null : 0,
                            width: side ? width : null,
                            height: side ? null : height,
                            child: AnalysisPanel(
                              analysis: analysis!,
                              pack: widget.pack,
                              contextual: true,
                              onSeek: (position) =>
                                  _scrub(c.activeStage, position),
                              onClose: () {
                                analysis.closePanel();
                                _reveal();
                              },
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    ),
  );

  Widget _chrome(Widget child, bool hidden) => Focus(
    onFocusChange: (focused) {
      if (focused &&
          FocusManager.instance.highlightMode ==
              FocusHighlightMode.traditional) {
        _keyboardFocus = true;
        _reveal();
      } else if (!focused && _keyboardFocus) {
        _keyboardFocus = false;
        _scheduleWatch();
      }
    },
    child: ExcludeFocus(
      excluding: hidden,
      child: ExcludeSemantics(
        excluding: hidden,
        child: IgnorePointer(
          ignoring: hidden,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: hidden ? 0 : 1,
            child: child,
          ),
        ),
      ),
    ),
  );

  Widget _footage(bool hidden) => LayoutBuilder(
    builder: (context, bounds) {
      final hasClip = Stage.values.any((stage) => c.clipOn(stage) != null);
      final dockSpace = _dockSpace(bounds.biggest);
      return Stack(
        fit: StackFit.expand,
        children: [
          Listener(
            // Reveal on contact, before tap recognition waits for a double tap.
            onPointerDown: hidden ? (_) => _reveal() : null,
            child: _stages(hidden),
          ),
          Positioned(
            left: 8,
            right: 8,
            top: 4,
            child: _chrome(_navigation(hasClip), hidden),
          ),
          if (hasClip)
            Positioned(
              left: dockSpace == null || !dockSpace.right ? 6 : null,
              right: dockSpace == null || dockSpace.right ? 6 : null,
              width: dockSpace?.width,
              bottom: 4,
              child: _chrome(
                Align(
                  alignment: dockSpace == null
                      ? Alignment.bottomCenter
                      : dockSpace.right
                      ? Alignment.bottomRight
                      : Alignment.bottomLeft,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: dockSpace?.width ?? 620,
                      maxHeight: math.max(64, bounds.maxHeight - 65),
                    ),
                    child: _dock(),
                  ),
                ),
                hidden,
              ),
            ),
          if (hidden)
            Positioned(
              right: 8,
              bottom: 8,
              child: _surface(
                IconButton(
                  key: const Key('show-review-controls'),
                  tooltip: 'Show review controls',
                  onPressed: _reveal,
                  icon: const Icon(Icons.visibility_outlined),
                ),
              ),
            ),
        ],
      );
    },
  );

  ({bool right, double width})? _dockSpace(Size footage) {
    final stage =
        _inspection ?? (c.clipOn(Stage.b) == null ? Stage.a : Stage.b);
    final aspect = c.player(stage).videoAspectRatio;
    if (aspect == null || !aspect.isFinite || aspect <= 0) return null;
    final height = c.hasBothClips && _inspection == null
        ? math.max(0.0, footage.height - _dividerHeight) * (1 - _split)
        : footage.height;
    final image = ReviewVideoProjection(
      Size(footage.width, height),
      aspect,
      c.viewFor(stage),
      mirror: false,
    ).image;
    final leftSpace = image.left - 12;
    final rightSpace = footage.width - image.right - 12;
    final sideWidth = math.max(leftSpace, rightSpace);
    if (sideWidth < 226) return null;
    return (right: rightSpace >= leftSpace, width: math.min(sideWidth, 360));
  }

  double get _split => (_splitPreview ?? c.splitFraction).clamp(.2, .8);

  Widget _surface(Widget child) => Material(
    color: const Color(0xEB151A21),
    borderRadius: BorderRadius.circular(14),
    child: Theme(
      data: _chromeTheme,
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: IconTheme.merge(
          data: const IconThemeData(color: Colors.white),
          child: child,
        ),
      ),
    ),
  );

  Widget _navigation(bool hasClip) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _surface(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BackButton(
              onPressed: () {
                if (widget.onClose != null) {
                  unawaited(widget.onClose!());
                } else {
                  Navigator.maybePop(context);
                }
              },
            ),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 260),
                child: Text(
                  c.project.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (_inspection != null && c.hasBothClips)
              IconButton(
                key: const Key('return-to-stack'),
                tooltip: 'Return to both clips',
                onPressed: () => setState(() => _inspection = null),
                icon: const Icon(Icons.splitscreen_outlined),
              ),
            if (!c.hasBothClips && hasClip)
              IconButton(
                key: Key('load-${c.clipOn(Stage.a) == null ? 'A' : 'B'}'),
                tooltip: 'Add comparison clip',
                onPressed: _busy
                    ? null
                    : () =>
                          _load(c.clipOn(Stage.a) == null ? Stage.a : Stage.b),
                icon: const Icon(Icons.video_library_outlined),
              ),
            if (a != null && c.clipOn(c.activeStage) != null)
              IconButton(
                key: const Key('analyze'),
                tooltip: a!.running
                    ? 'Analyzing'
                    : a!.result == null
                    ? 'Analyze'
                    : 'Analyze again',
                onPressed: a!.running ? null : _requestAnalysis,
                icon: const Icon(Icons.insights),
              ),
          ],
        ),
      ),
      if (_error != null || widget.notice != null)
        _surface(
          Padding(
            padding: const EdgeInsets.all(8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _error ?? widget.notice!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
    ],
  );

  Widget _dock() => _surface(
    SingleChildScrollView(
      reverse: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          key: const Key('review-dock'),
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_aligning && c.hasBothClips)
              _alignment()
            else if (c.locked && c.linkedRange != null)
              _linkedTimeline()
            else
              _independentTimeline(),
            if (_loopEditing && c.locked && c.linkedRange != null)
              _loopEditor(),
            if (_fineOffset && c.sync != null) _offsetControls(),
            if (_marking && widget.eventConfirmed)
              MarkBar(
                controller: c,
                pack: widget.pack,
                onMark: _mark,
                enabled: !_busy,
              ),
            if (_drawing || _tool == ReviewTool.zoom)
              ReviewTools(
                controller: c,
                tool: _tool,
                showDrawing: _drawing,
                onToolChanged: (tool) => setState(() => _tool = tool),
                run: _run,
              ),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                IconButton(
                  key: const Key('play'),
                  tooltip: c.playing ? 'Pause (Space)' : 'Play (Space)',
                  onPressed: _busy ? null : () => _run(c.togglePlay),
                  icon: Icon(c.playing ? Icons.pause : Icons.play_arrow),
                ),
                PopupMenuButton<double>(
                  key: const Key('rate'),
                  tooltip: 'Playback speed',
                  enabled: !_busy,
                  onOpened: _menuOpened,
                  onCanceled: _menuClosed,
                  onSelected: (rate) {
                    _menuClosed();
                    unawaited(_run(() => c.setRate(rate)));
                  },
                  itemBuilder: (_) => [
                    for (final rate in playbackRates)
                      CheckedPopupMenuItem(
                        key: Key('rate-$rate'),
                        value: rate,
                        checked: rate == c.rate,
                        child: Text(_rateLabel(rate)),
                      ),
                  ],
                  child: SizedBox(
                    width: 56,
                    height: 48,
                    child: Center(child: Text(_rateLabel(c.rate))),
                  ),
                ),
                if (c.hasBothClips)
                  if (c.sync == null)
                    Tooltip(
                      message: 'Not linked · Align',
                      child: TextButton(
                        key: const Key('lock'),
                        onPressed: _busy || _aligning ? null : _startAlignment,
                        child: const Text('Align'),
                      ),
                    )
                  else
                    IconButton(
                      key: const Key('lock'),
                      tooltip: c.locked
                          ? 'Linked · Unlink'
                          : 'Independent · Relink',
                      onPressed: _busy || _aligning
                          ? null
                          : () => _run(() => c.setLocked(!c.locked)),
                      icon: Icon(c.locked ? Icons.link : Icons.link_off),
                    ),
                _toolsMenu(),
                if (!c.playing) ...[
                  IconButton(
                    key: const Key('step-back'),
                    tooltip: 'Previous frame (←)',
                    onPressed: _busy
                        ? null
                        : () => _run(() => c.stepFrame(forward: false)),
                    icon: const Icon(Icons.skip_previous_rounded),
                  ),
                  IconButton(
                    key: const Key('step-forward'),
                    tooltip: 'Next frame (→)',
                    onPressed: _busy
                        ? null
                        : () => _run(() => c.stepFrame(forward: true)),
                    icon: const Icon(Icons.skip_next_rounded),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    ),
  );

  String _rateLabel(double rate) => '${rate == 1 ? '1' : rate}×';

  void _menuOpened() {
    _modal = true;
    _reveal();
  }

  void _menuClosed() {
    _modal = false;
    _scheduleWatch();
  }

  Widget _toolsMenu() => PopupMenuButton<String>(
    key: const Key('review-tools'),
    tooltip: 'Review tools',
    icon: const Icon(Icons.tune),
    onOpened: _menuOpened,
    onCanceled: _menuClosed,
    onSelected: (action) {
      _modal = false;
      switch (action) {
        case 'align':
          unawaited(_startAlignment());
        case 'clear-sync':
          setState(() => _fineOffset = false);
          unawaited(_run(c.clearSync));
        case 'fine-offset':
          setState(() {
            _fineOffset = !_fineOffset;
            _loopEditing = false;
            _marking = false;
            _drawing = false;
            _tool = null;
          });
          if (_fineOffset) unawaited(_run(c.pause));
        case 'mirror':
          unawaited(_run(c.toggleMirrorB));
        case 'swap':
          unawaited(_run(c.swapStages));
        case 'replace-A':
          unawaited(_load(Stage.a));
        case 'replace-B':
          unawaited(_load(Stage.b));
        case 'remove-B':
          unawaited(
            _run(() async {
              await c.clearStage(Stage.b);
              if (mounted) setState(() => _inspection = null);
            }),
          );
        case 'inspect-A':
          _inspect(Stage.a);
        case 'inspect-B':
          _inspect(Stage.b);
        case 'annotate':
          unawaited(_annotate());
        case 'mark-mode':
          if (!widget.eventConfirmed) {
            if (widget.onChooseEvent != null) {
              unawaited(_run(widget.onChooseEvent!));
            }
          } else {
            setState(() {
              _marking = !_marking;
              _drawing = false;
              _tool = null;
              _loopEditing = false;
            });
            if (_marking) unawaited(_run(c.pause));
          }
        case 'pencil':
          setState(() {
            _drawing = !_drawing;
            _marking = false;
            _loopEditing = false;
            _tool = null;
          });
          if (_drawing) unawaited(_run(c.pause));
        case 'zoom-view':
          setState(() {
            _tool = _tool == ReviewTool.zoom ? null : ReviewTool.zoom;
            _drawing = false;
            _marking = false;
            _loopEditing = false;
          });
        case 'loop-edit':
          setState(() {
            _loopEditing = !_loopEditing;
            _marking = false;
            _drawing = false;
            _tool = null;
          });
        case 'pin-controls':
          unawaited(_run(() => c.setControlsPinned(!c.controlsPinned)));
        case 'undo':
          unawaited(_run(c.undo));
        case 'review-event':
          if (widget.onChooseEvent != null) {
            unawaited(_run(widget.onChooseEvent!));
          }
      }
      _scheduleWatch();
    },
    itemBuilder: (_) => [
      if (c.hasBothClips) ...[
        _menu(
          'align',
          c.sync == null ? 'Align' : 'Adjust alignment',
          Icons.link,
        ),
        if (c.sync != null)
          _menu('fine-offset', 'Fine-tune offset', Icons.tune),
        if (c.locked && c.linkedRange != null)
          _menu(
            'loop-edit',
            _loopEditing ? 'Hide loop controls' : 'Edit loop',
            Icons.repeat,
          ),
      ],
      _menu('pencil', _drawing ? 'Close drawing' : 'Draw', Icons.edit_outlined),
      _menu(
        'zoom-view',
        _tool == ReviewTool.zoom ? 'Close framing' : 'Zoom and pan',
        Icons.zoom_in,
      ),
      _menu(
        'mark-mode',
        _marking ? 'Close grading' : 'Grade a moment',
        Icons.fact_check_outlined,
      ),
      _menu('annotate', 'Note at this moment', Icons.sticky_note_2_outlined),
      _menu('undo', 'Undo (Ctrl+Z)', Icons.undo, enabled: c.canUndo),
      _menu(
        'pin-controls',
        c.controlsPinned ? 'Unpin controls' : 'Pin controls',
        Icons.push_pin_outlined,
      ),
      if (widget.onChooseEvent != null)
        _menu(
          'review-event',
          widget.eventConfirmed ? widget.pack.event.label : 'Choose event',
          Icons.sports,
        ),
      const PopupMenuDivider(),
      if (c.clipOn(Stage.a) != null)
        _menu('replace-A', 'Replace reference', Icons.video_file_outlined),
      if (c.clipOn(Stage.b) != null)
        _menu('replace-B', 'Replace subject', Icons.video_file_outlined),
      if (c.hasBothClips) ...[
        _menu(
          'mirror',
          c.mirrorB ? 'Unmirror subject' : 'Mirror subject',
          Icons.flip,
        ),
        _menu('swap', 'Swap reference and subject', Icons.swap_vert),
        _menu(
          'inspect-A',
          _inspection == Stage.a ? 'Return to both clips' : 'Inspect reference',
          Icons.crop_square,
        ),
        _menu(
          'inspect-B',
          _inspection == Stage.b ? 'Return to both clips' : 'Inspect subject',
          Icons.crop_square,
        ),
        if (c.sync != null)
          _menu('clear-sync', 'Clear alignment', Icons.link_off),
        _menu(
          'remove-B',
          'Remove subject from review',
          Icons.remove_circle_outline,
        ),
      ],
    ],
  );

  PopupMenuItem<String> _menu(
    String value,
    String label,
    IconData icon, {
    bool enabled = true,
  }) => PopupMenuItem(
    key: Key(value),
    value: value,
    enabled: enabled && !_busy,
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
    ),
  );

  Widget _alignment() {
    final reference = _alignmentStage == Stage.a;
    void changeStep(Stage stage) {
      c.setActiveStage(stage);
      setState(() => _alignmentStage = stage);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 0, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  reference
                      ? '1 of 2 · Find the event in the reference'
                      : '2 of 2 · Find the same event in the subject',
                ),
              ),
              IconButton(
                tooltip: 'Exit alignment',
                onPressed: _busy
                    ? null
                    : () => setState(() => _aligning = false),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        _timeline(_alignmentStage),
        Wrap(
          alignment: WrapAlignment.end,
          children: [
            if (!reference)
              TextButton(
                onPressed: _busy ? null : () => changeStep(Stage.a),
                child: const Text('Reference'),
              ),
            if (reference)
              FilledButton(
                key: const Key('align-next'),
                onPressed: _busy ? null : () => changeStep(Stage.b),
                child: const Text('Set reference'),
              )
            else
              FilledButton(
                key: const Key('set-sync'),
                onPressed: _busy ? null : _linkHere,
                child: const Text('Link here'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _independentTimeline() {
    final stage = c.activeStage;
    if (!c.hasBothClips || _inspection != null) {
      return _timeline(_inspection ?? stage);
    }
    return Row(
      children: [
        for (final s in Stage.values)
          IconButton(
            key: Key('seek-${s.name}'),
            tooltip: 'Seek ${stageName(s)}',
            isSelected: s == stage,
            onPressed: () => c.setActiveStage(s),
            icon: Text(s == Stage.a ? 'A' : 'B'),
          ),
        Expanded(child: _timeline(stage, showLabel: false)),
      ],
    );
  }

  Widget _timeline(Stage stage, {bool showLabel = true}) {
    final player = c.player(stage);
    return Timeline(
      key: Key('timeline-${stage.name.toUpperCase()}'),
      label: stageName(stage),
      showLabel: showLabel,
      position: player.position,
      duration: player.duration,
      marks: c.marksFor(stage),
      onScrub: (position) => _scrub(stage, position),
    );
  }

  Widget _linkedTimeline() {
    final range = c.linkedRange!;
    final aPlayer = c.player(Stage.a), bPlayer = c.player(Stage.b);
    final offset = Duration(milliseconds: c.sync!.offsetMs);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            children: [
              SyncStatusPill(controller: c),
              Text('A ${formatTime(aPlayer.position)}'),
              Text('B ${formatTime(bPlayer.position)}'),
            ],
          ),
        ),
        Timeline(
          key: const Key('timeline-linked'),
          label: 'Linked timeline',
          showLabel: false,
          position: aPlayer.position,
          duration: range.end,
          start: range.start,
          secondaryPosition: bPlayer.position - offset,
          marks: c.marksFor(Stage.a),
          secondaryMarks: c.marksFor(Stage.b),
          secondaryOffset: offset,
          onScrub: (position) {
            final stage = c.activeStage;
            _scrub(stage, stage == Stage.a ? position : position + offset);
          },
        ),
      ],
    );
  }

  Widget _offsetControls() => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      IconButton(
        key: const Key('offset-earlier'),
        tooltip: 'Move subject 10 milliseconds earlier',
        onPressed: _busy
            ? null
            : () =>
                  _run(() => c.adjustOffset(const Duration(milliseconds: -10))),
        icon: const Icon(Icons.remove),
      ),
      Text('Subject offset ${formatOffset(c.sync!.offsetMs)}'),
      IconButton(
        key: const Key('offset-later'),
        tooltip: 'Move subject 10 milliseconds later',
        onPressed: _busy
            ? null
            : () =>
                  _run(() => c.adjustOffset(const Duration(milliseconds: 10))),
        icon: const Icon(Icons.add),
      ),
      IconButton(
        tooltip: 'Close offset adjustment',
        onPressed: () => setState(() => _fineOffset = false),
        icon: const Icon(Icons.close),
      ),
    ],
  );

  Widget _loopEditor() {
    final range = c.linkedRange!;
    final loop = c.activeLoop;
    final start = range.start.inMilliseconds.toDouble();
    final end = range.end.inMilliseconds.toDouble();
    if (end <= start) return const SizedBox.shrink();
    final values =
        _loopPreview ??
        RangeValues(
          (loop?.start ?? range.start).inMilliseconds.toDouble(),
          (loop?.end ?? range.end).inMilliseconds.toDouble(),
        );
    return Column(
      children: [
        Row(
          children: [
            const SizedBox(width: 8),
            const Expanded(child: Text('Loop · drag start and end')),
            TextButton(
              key: const Key('clear-loop'),
              onPressed: loop == null ? null : () => _run(c.clearLoop),
              child: const Text('Clear'),
            ),
            IconButton(
              tooltip: 'Hide loop controls',
              onPressed: () => setState(() => _loopEditing = false),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        RangeSlider(
          key: const Key('loop-handles'),
          min: start,
          max: end,
          values: RangeValues(
            values.start.clamp(start, end),
            values.end.clamp(start, end),
          ),
          labels: RangeLabels(
            formatTime(Duration(milliseconds: values.start.round())),
            formatTime(Duration(milliseconds: values.end.round())),
          ),
          semanticFormatterCallback: (value) =>
              formatTime(Duration(milliseconds: value.round())),
          onChanged: _busy
              ? null
              : (value) => setState(() => _loopPreview = value),
          onChangeEnd: _busy
              ? null
              : (value) {
                  setState(() => _loopPreview = null);
                  final from = value.start.round(), to = value.end.round();
                  if (from < to) {
                    unawaited(
                      _run(
                        () => c.setLoop(
                          Duration(milliseconds: from),
                          Duration(milliseconds: to),
                        ),
                      ),
                    );
                  }
                },
        ),
        Wrap(
          children: [
            TextButton(
              key: const Key('set-loop'),
              onPressed: _busy || loop != null
                  ? null
                  : () => _run(() => c.setLoop(range.start, range.end)),
              child: const Text('Loop this range'),
            ),
            if (loop != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  '${formatTime(loop.start)} – ${formatTime(loop.end)}',
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _stages(bool hidden) => LayoutBuilder(
    builder: (context, bounds) {
      final stages = c.hasBothClips
          ? Stage.values
          : [c.clipOn(Stage.b) != null ? Stage.b : Stage.a];
      final inspection = c.hasBothClips ? _inspection : null;
      final total = bounds.maxHeight;
      const divider = _dividerHeight;
      final dividerTouchHeight = math.min(48.0, total * .35);
      final content = math.max(0.0, total - divider);
      final split = _split;
      final cut = content * split;
      return Stack(
        children: [
          if (c.hasBothClips && inspection == null)
            Positioned(
              top: cut,
              left: 0,
              right: 0,
              height: divider,
              child: const ColoredBox(color: Color(0xFF151A21)),
            ),
          for (final stage in stages)
            Positioned(
              key: ValueKey(stage),
              top: inspection != null || stage == Stage.a || stages.length == 1
                  ? 0
                  : cut + divider,
              height: inspection != null || stages.length == 1
                  ? total
                  : stage == Stage.a
                  ? cut
                  : content - cut,
              left: 0,
              right: 0,
              child: Offstage(
                offstage: inspection != null && inspection != stage,
                child: StagePanel(
                  key: Key('stage-${stage.name.toUpperCase()}'),
                  controller: c,
                  stage: stage,
                  hidden: hidden,
                  navigationInset:
                      stage == Stage.a ||
                          inspection != null ||
                          stages.length == 1
                      ? 52
                      : 2,
                  onLoad: () => _load(stage),
                  onSelect: () => _showStage(stage),
                  onInspect: c.hasBothClips && !_aligning && _tool == null
                      ? () => _inspect(stage)
                      : null,
                  video: ReviewStageVideo(
                    controller: c,
                    stage: stage,
                    tool: _tool,
                    onSelected: () => _showStage(stage),
                    run: _run,
                  ),
                ),
              ),
            ),
          if (c.hasBothClips && inspection == null)
            Positioned(
              top: cut + (divider - dividerTouchHeight) / 2,
              height: dividerTouchHeight,
              width: 96,
              left: (bounds.maxWidth - 96) / 2,
              child: StageDivider(
                hidden: hidden,
                fraction: split,
                onDrag: (delta) {
                  if (content <= 0) return;
                  _reveal();
                  setState(() {
                    _splitPreview =
                        ((_splitPreview ?? c.splitFraction) + delta / content)
                            .clamp(.2, .8);
                  });
                },
                onEnd: () {
                  final preview = _splitPreview;
                  if (preview == null) return;
                  unawaited(_saveSplit(preview));
                },
                onAdjust: (delta) =>
                    unawaited(_saveSplit((split + delta).clamp(.2, .8))),
              ),
            ),
        ],
      );
    },
  );

  Future<void> _saveSplit(double fraction) async {
    await _run(() => c.setSplitFraction(fraction));
    if (mounted) setState(() => _splitPreview = null);
  }
}
