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

class _HighlightScreenState extends State<HighlightScreen> {
  Offset? _start;
  Rect? _area;
  var _reading = false;
  String? _read;
  final _text = TextEditingController();

  /// Areas smaller than this (photo pixels) are taken as a stray touch.
  static const _minSide = 12.0;

  @override
  void dispose() {
    _text.dispose();
    unawaited(widget.photo.dispose());
    super.dispose();
  }

  Size get _size => widget.photo.size;

  Offset _toPhoto(Offset local, double scale) => Offset(
    (local.dx / scale).clamp(0, _size.width),
    (local.dy / scale).clamp(0, _size.height),
  );

  Future<void> _readArea() async {
    final area = _area;
    if (area == null) return;
    if (area.width < _minSide || area.height < _minSide) {
      setState(() => _area = null);
      return;
    }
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

  void _redo() => setState(() {
    _area = null;
    _read = null;
    _text.clear();
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final prompt = switch (widget.step) {
      MarkStep.name => l10n.markDragName,
      MarkStep.strength => l10n.markDragStrength,
      MarkStep.words => l10n.markDragWords,
    };
    final read = _read;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(prompt, style: theme.textTheme.titleMedium),
            ),
            // The photo does not scroll, so a drag always highlights.
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: _size.width / _size.height,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final scale = box.maxWidth / _size.width;
                      final area = _area;
                      return GestureDetector(
                        key: const Key('highlightArea'),
                        behavior: HitTestBehavior.opaque,
                        onPanStart: _reading
                            ? null
                            : (d) => setState(() {
                                _start = _toPhoto(d.localPosition, scale);
                                _area = null;
                                _read = null;
                              }),
                        onPanUpdate: _reading
                            ? null
                            : (d) {
                                final start = _start;
                                if (start == null) return;
                                setState(
                                  () => _area = Rect.fromPoints(
                                    start,
                                    _toPhoto(d.localPosition, scale),
                                  ),
                                );
                              },
                        onPanEnd: _reading ? null : (_) => _readArea(),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: Image.file(
                                File(widget.photo.path),
                                fit: BoxFit.fill,
                                errorBuilder: (_, _, _) => ColoredBox(
                                  color: colors.surfaceContainerHighest,
                                ),
                              ),
                            ),
                            if (area != null)
                              Positioned(
                                left: area.left * scale,
                                top: area.top * scale,
                                width: area.width * scale,
                                height: area.height * scale,
                                child: IgnorePointer(
                                  child: DecoratedBox(
                                    key: const Key('highlightBox'),
                                    decoration: BoxDecoration(
                                      color: Colors.yellow.withValues(
                                        alpha: 0.3,
                                      ),
                                      border: Border.all(
                                        color: Colors.yellow.shade700,
                                        width: 3,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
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
                  else if (read != null && read.isEmpty)
                    Text(
                      l10n.markNothingThere,
                      key: const Key('areaNothing'),
                      style: theme.textTheme.bodyLarge,
                    )
                  else if (read != null)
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
                  if (read != null && read.isNotEmpty)
                    FilledButton(
                      key: const Key('areaConfirm'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                      onPressed: _text.text.trim().isEmpty
                          ? null
                          : () => Navigator.of(
                              context,
                            ).pop(AreaConfirmed(read: read, text: _text.text)),
                      child: Text(l10n.markConfirm),
                    ),
                  Row(
                    children: [
                      if (_area != null && !_reading)
                        Expanded(
                          child: TextButton.icon(
                            key: const Key('areaRedo'),
                            icon: const Icon(Icons.highlight_alt),
                            label: Text(l10n.markRedo),
                            onPressed: _redo,
                          ),
                        ),
                      Expanded(
                        child: TextButton.icon(
                          key: const Key('areaRetake'),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: Text(l10n.markRetake),
                          onPressed: _reading
                              ? null
                              : () =>
                                    Navigator.of(context)
                                        .pop(const AreaRetake()),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
