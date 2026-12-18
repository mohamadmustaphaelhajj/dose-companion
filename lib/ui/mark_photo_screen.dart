import 'dart:async';
import 'dart:io';

import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../scan/label_scanner.dart';

/// What the person highlights in one step of "Mark it on a photo".
enum MarkStep { name, strength, words }

/// How a highlight step ended.
sealed class AreaOutcome {
  const AreaOutcome();
}

/// The person confirmed [text]; [read] is what the phone read before any
/// correction.
final class AreaConfirmed extends AreaOutcome {
  const AreaConfirmed({required this.read, required this.text});
  final String read;
  final String text;
}

/// The person wants another photo for this step.
final class AreaRetake extends AreaOutcome {
  const AreaRetake();
}

/// The name from a confirmed highlight, as typed or read.
String markedName(String text) => text.replaceAll(RegExp(r'\s+'), ' ').trim();

/// The strength from a confirmed highlight, normalized such as `2.5 mg`;
/// the text as confirmed when no single strength is found.
String markedStrength(String text) =>
    LabelParser.parse(text).strength ?? markedName(text);

/// The words from a vitamin's confirmed highlight.
List<String> markedWords(String text) => LabelMatcher.tokenCandidates(text);

/// The photo for one step. The person drags a finger over the name (or
/// strength, or a vitamin's brand); only that area is read, enlarged; they
/// correct it if needed and confirm. Nothing is highlighted for them. The
/// photo is only in memory and deleted when this closes (spec 9.1 step 8).
class HighlightScreen extends StatefulWidget {
  const HighlightScreen({
    super.key,
    required this.photo,
    required this.step,
    required this.scanner,
    required this.title,
  });

  final LabelPhoto photo;
  final MarkStep step;
  final LabelScanner scanner;

  /// Such as "Step 1 of 2".
  final String title;

  @override
  State<HighlightScreen> createState() => _HighlightScreenState();
}

class _HighlightScreenState extends State<HighlightScreen>
    with SingleTickerProviderStateMixin {
  // Like the iPhone's crop: a frame sits on the photo; the person pinches
  // and drags the photo under it, or drags the frame's corners and edges.
  // When they let go, the frame settles back to the centre and the photo
  // zooms so the same text fills it. Positions are in screen points inside
  // the photo area ("view"); the photo is drawn at [_offset] and [_scale].

  /// Room kept around the frame when it settles.
  static const _margin = 24.0;
  static const _minFrame = 44.0;

  /// The most the photo is enlarged, relative to fitting it in the view.
  static const _maxZoom = 8.0;

  Size? _view;
  var _scale = 1.0;
  var _offset = Offset.zero;
  var _frame = Rect.zero;

  // Gesture start values.
  var _startScale = 1.0;
  var _startOffset = Offset.zero;
  var _startFocal = Offset.zero;

  /// True while a finger is on the photo or the frame.
  var _touching = false;

  late final AnimationController _settle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  )..addListener(_animate);
  ({double scale, Offset offset, Rect frame})? _from;
  ({double scale, Offset offset, Rect frame})? _to;

  var _reading = false;
  String? _read;
  final _text = TextEditingController();

  @override
  void dispose() {
    _settle.dispose();
    _text.dispose();
    unawaited(widget.photo.dispose());
    super.dispose();
  }

  Size get _photo => widget.photo.size;

  double get _fitScale {
    final view = _view!;
    return (view.width / _photo.width) < (view.height / _photo.height)
        ? view.width / _photo.width
        : view.height / _photo.height;
  }

  Rect get _photoRect => _offset & (_photo * _scale);

  /// The part of the photo inside the frame, in photo pixels.
  Rect get _area => Rect.fromLTRB(
    (_frame.left - _offset.dx) / _scale,
    (_frame.top - _offset.dy) / _scale,
    (_frame.right - _offset.dx) / _scale,
    (_frame.bottom - _offset.dy) / _scale,
  ).intersect(Offset.zero & _photo);

  /// Fits the photo and puts a wide frame (a name is a long, thin strip)
  /// on its middle; or, when the view changes size, keeps what the frame
  /// shows.
  void _layout(Size view) {
    if (_view == view) return;
    final first = _view == null;
    final area = first ? null : _area;
    _view = view;
    if (first) {
      _scale = _fitScale;
      final shown = _photo * _scale;
      _offset = Offset(
        (view.width - shown.width) / 2,
        (view.height - shown.height) / 2,
      );
      final width = shown.width * 0.85;
      final height = (width * 0.3).clamp(_minFrame, shown.height * 0.9);
      _frame = Rect.fromCenter(
        center: view.center(Offset.zero),
        width: width,
        height: height.toDouble(),
      );
      return;
    }
    final target = _settled(area!);
    _scale = target.scale;
    _offset = target.offset;
    _frame = target.frame;
  }

  /// Where the frame and photo end up for [area]: frame centred and as big
  /// as fits, photo zoomed so [area] fills it.
  ({double scale, Offset offset, Rect frame}) _settled(Rect area) {
    final view = _view!;
    final room = Size(view.width - 2 * _margin, view.height - 2 * _margin);
    var scale = room.width / area.width;
    if (area.height * scale > room.height) scale = room.height / area.height;
    scale = scale.clamp(_fitScale, _fitScale * _maxZoom).toDouble();
    final frame = Rect.fromCenter(
      center: view.center(Offset.zero),
      width: area.width * scale,
      height: area.height * scale,
    );
    final offset = frame.topLeft - area.topLeft * scale;
    return (scale: scale, offset: offset, frame: frame);
  }

  void _settleNow() {
    final area = _area;
    if (area.isEmpty) return;
    _from = (scale: _scale, offset: _offset, frame: _frame);
    _to = _settled(area);
    unawaited(_settle.forward(from: 0));
  }

  void _animate() {
    final from = _from;
    final to = _to;
    if (from == null || to == null) return;
    final t = Curves.easeOut.transform(_settle.value);
    setState(() {
      _scale = from.scale + (to.scale - from.scale) * t;
      _offset = Offset.lerp(from.offset, to.offset, t)!;
      _frame = Rect.lerp(from.frame, to.frame, t)!;
    });
  }

  /// Keeps the photo covering the frame.
  void _keepCovering() {
    final min = [
      _frame.width / _photo.width,
      _frame.height / _photo.height,
    ].reduce((a, b) => a > b ? a : b);
    if (_scale < min) _scale = min;
    final shown = _photo * _scale;
    _offset = Offset(
      _offset.dx.clamp(_frame.right - shown.width, _frame.left).toDouble(),
      _offset.dy.clamp(_frame.bottom - shown.height, _frame.top).toDouble(),
    );
  }

  void _photoStart(ScaleStartDetails d) {
    _settle.stop();
    _startScale = _scale;
    _startOffset = _offset;
    _startFocal = d.localFocalPoint;
    setState(() {
      _touching = true;
      _read = null;
    });
  }

  void _photoUpdate(ScaleUpdateDetails d) {
    // The point of the photo under the fingers stays under them.
    final under = (_startFocal - _startOffset) / _startScale;
    setState(() {
      _scale = (_startScale * d.scale)
          .clamp(_fitScale * 0.5, _fitScale * _maxZoom)
          .toDouble();
      _offset = d.localFocalPoint - under * _scale;
      _keepCovering();
    });
  }

  void _touchEnd() {
    setState(() => _touching = false);
    _settleNow();
  }

  /// Moves the frame's sides named by [sides] (l, t, r, b) by [delta],
  /// keeping it on the photo and the view, and not too small.
  void _frameUpdate(String sides, Offset delta) {
    final bounds = _photoRect.intersect(Offset.zero & _view!);
    var r = _frame;
    double side(double v, double lo, double hi) => v.clamp(lo, hi).toDouble();
    setState(() {
      _read = null;
      if (sides.contains('l')) {
        r = Rect.fromLTRB(
          side(r.left + delta.dx, bounds.left, r.right - _minFrame),
          r.top,
          r.right,
          r.bottom,
        );
      }
      if (sides.contains('r')) {
        r = Rect.fromLTRB(
          r.left,
          r.top,
          side(r.right + delta.dx, r.left + _minFrame, bounds.right),
          r.bottom,
        );
      }
      if (sides.contains('t')) {
        r = Rect.fromLTRB(
          r.left,
          side(r.top + delta.dy, bounds.top, r.bottom - _minFrame),
          r.right,
          r.bottom,
        );
      }
      if (sides.contains('b')) {
        r = Rect.fromLTRB(
          r.left,
          r.top,
          r.right,
          side(r.bottom + delta.dy, r.top + _minFrame, bounds.bottom),
        );
      }
      _frame = r;
    });
  }

  Future<void> _readArea() async {
    final area = _area;
    if (area.isEmpty) return;
    setState(() {
      _reading = true;
      _read = null;
    });
    String read;
    try {
      read = await widget.scanner.readArea(widget.photo, area);
    } on LabelReadException {
      read = '';
    }
    if (!mounted) return;
    setState(() {
      _reading = false;
      _read = read.trim();
      _text.text = switch (widget.step) {
        MarkStep.name || MarkStep.words => markedName(read),
        MarkStep.strength => markedStrength(read),
      };
    });
  }

  /// A touch target on a corner or edge of the frame.
  Widget _handle(String sides, Offset at) {
    const size = 48.0;
    return Positioned(
      left: at.dx - size / 2,
      top: at.dy - size / 2,
      width: size,
      height: size,
      child: GestureDetector(
        key: Key('frame-$sides'),
        behavior: HitTestBehavior.opaque,
        onPanStart: (_) {
          _settle.stop();
          setState(() => _touching = true);
        },
        onPanUpdate: (d) => _frameUpdate(sides, d.delta),
        onPanEnd: (_) => _touchEnd(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final prompt = switch (widget.step) {
      MarkStep.name => l10n.markDragName,
      MarkStep.strength => l10n.markDragStrength,
      MarkStep.words => l10n.markDragWords,
    };
    final read = _read;
    final busy = _reading || _settle.isAnimating;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: FilledButton(
              key: const Key('cropDone'),
              // The app's buttons are full width; not in the top bar.
              style: FilledButton.styleFrom(minimumSize: const Size(72, 40)),
              onPressed: busy || _touching ? null : _readArea,
              child: Text(l10n.markReadArea),
            ),
          ),
        ],
      ),
      // The keyboard covers the panel instead of resizing the photo.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(prompt, style: theme.textTheme.titleMedium),
            ),
            Expanded(
              child: ClipRect(
                child: LayoutBuilder(
                  builder: (context, box) {
                    _layout(box.biggest);
                    final f = _frame;
                    final photo = _photoRect;
                    return Stack(
                      children: [
                        Positioned.fill(
                          child: GestureDetector(
                            key: const Key('cropPhoto'),
                            behavior: HitTestBehavior.opaque,
                            onScaleStart: _reading ? null : _photoStart,
                            onScaleUpdate: _reading ? null : _photoUpdate,
                            onScaleEnd: _reading ? null : (_) => _touchEnd(),
                            child: const ColoredBox(color: Colors.black),
                          ),
                        ),
                        Positioned.fromRect(
                          rect: photo,
                          child: IgnorePointer(
                            child: Image.file(
                              File(widget.photo.path),
                              fit: BoxFit.fill,
                              errorBuilder: (_, _, _) =>
                                  const ColoredBox(color: Colors.blueGrey),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              key: const Key('cropFrame'),
                              painter: _FramePainter(f),
                            ),
                          ),
                        ),
                        if (!_reading) ...[
                          _handle('lt', f.topLeft),
                          _handle('rt', f.topRight),
                          _handle('rb', f.bottomRight),
                          _handle('lb', f.bottomLeft),
                          _handle('l', f.centerLeft),
                          _handle('r', f.centerRight),
                          _handle('t', f.topCenter),
                          _handle('b', f.bottomCenter),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ),
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                16 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 150),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_reading)
                      Row(
                        key: const Key('areaReading'),
                        children: [
                          const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 12),
                          Text(l10n.markReading),
                        ],
                      )
                    else if (read == null)
                      Text(l10n.markAdjust, style: theme.textTheme.bodyLarge)
                    else if (read.isEmpty)
                      Text(
                        l10n.markNothingThere,
                        key: const Key('areaNothing'),
                        style: theme.textTheme.bodyLarge,
                      )
                    else ...[
                      TextField(
                        key: const Key('areaText'),
                        controller: _text,
                        decoration: InputDecoration(
                          labelText: l10n.markPhoneRead,
                          border: const OutlineInputBorder(),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        key: const Key('areaConfirm'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                        ),
                        onPressed: _text.text.trim().isEmpty
                            ? null
                            : () => Navigator.of(context).pop(
                                AreaConfirmed(read: read, text: _text.text),
                              ),
                        child: Text(l10n.markConfirm),
                      ),
                    ],
                    const SizedBox(height: 8),
                    TextButton.icon(
                      key: const Key('areaRetake'),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: Text(l10n.markRetake),
                      onPressed: _reading
                          ? null
                          : () => Navigator.of(context).pop(const AreaRetake()),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dims outside the frame and draws its border and corner brackets.
class _FramePainter extends CustomPainter {
  _FramePainter(this.frame);
  final Rect frame;

  @override
  void paint(Canvas canvas, Size size) {
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(frame);
    canvas.drawPath(outside, Paint()..color = Colors.black54);
    canvas.drawRect(
      frame,
      Paint()
        ..color = Colors.white70
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    final bracket = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.square;
    final len = (frame.shortestSide / 3).clamp(8, 24).toDouble();
    for (final (corner, dx, dy) in [
      (frame.topLeft, 1.0, 1.0),
      (frame.topRight, -1.0, 1.0),
      (frame.bottomRight, -1.0, -1.0),
      (frame.bottomLeft, 1.0, -1.0),
    ]) {
      canvas
        ..drawLine(corner, corner + Offset(dx * len, 0), bracket)
        ..drawLine(corner, corner + Offset(0, dy * len), bracket);
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.frame != frame;
}
