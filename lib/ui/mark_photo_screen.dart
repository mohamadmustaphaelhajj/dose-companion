import 'dart:async';
import 'dart:io';

import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../scan/label_scanner.dart';

/// What the person marked on the photo.
final class MarkResult {
  const MarkResult({this.name, this.strength, this.words = const []});

  /// The name as the phone read it, and the strength (normalized when it
  /// can be).
  final String? name;
  final String? strength;

  /// Vitamins: the words of the lines tapped.
  final List<String> words;
}

enum _Mark { name, strength }

/// The name from a marked line: the parser's reading of it when it finds
/// one, otherwise the line as read.
String markedName(String line) => LabelParser.parse(line).name ?? line.trim();

/// The strength from a marked line, normalized such as `2.5 mg`; the line
/// as read when no single strength is found.
String markedStrength(String line) =>
    LabelParser.parse(line).strength ?? line.trim();

/// The photo with a box on each line of text the phone read. The person
/// taps a line and says it is the name or the strength (prescriptions), or
/// taps the lines whose words identify the bottle (vitamins). The photo is
/// only in memory and deleted when this closes (spec 9.1 step 8).
class MarkPhotoScreen extends StatefulWidget {
  const MarkPhotoScreen({
    super.key,
    required this.photo,
    required this.vitamin,
  });

  final MarkablePhoto photo;
  final bool vitamin;

  @override
  State<MarkPhotoScreen> createState() => _MarkPhotoScreenState();
}

class _MarkPhotoScreenState extends State<MarkPhotoScreen> {
  final _marks = <int, _Mark>{};
  final _picked = <int>{};

  @override
  void dispose() {
    unawaited(widget.photo.dispose());
    super.dispose();
  }

  List<MarkLine> get _lines => widget.photo.lines;

  Future<void> _tap(int i) async {
    if (widget.vitamin) {
      setState(() {
        if (!_picked.remove(i)) _picked.add(i);
      });
      return;
    }
    final l10n = AppLocalizations.of(context);
    final mark = await showModalBottomSheet<_Mark?>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                _lines[i].text,
                style: Theme.of(c).textTheme.titleMedium,
              ),
            ),
            ListTile(
              key: const Key('markName'),
              leading: const Icon(Icons.label_outline),
              title: Text(l10n.markAsName),
              onTap: () => Navigator.of(c).pop(_Mark.name),
            ),
            ListTile(
              key: const Key('markStrength'),
              leading: const Icon(Icons.straighten),
              title: Text(l10n.markAsStrength),
              onTap: () => Navigator.of(c).pop(_Mark.strength),
            ),
            if (_marks.containsKey(i))
              ListTile(
                key: const Key('markClear'),
                leading: const Icon(Icons.close),
                title: Text(l10n.markClear),
                onTap: () => Navigator.of(c).pop(null),
              ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    setState(() {
      if (mark == null) {
        _marks.remove(i);
        return;
      }
      // One line per field.
      _marks.removeWhere((_, m) => m == mark);
      _marks[i] = mark;
    });
  }

  String? _line(_Mark mark) {
    for (final MapEntry(:key, :value) in _marks.entries) {
      if (value == mark) return _lines[key].text;
    }
    return null;
  }

  MarkResult _result() {
    if (widget.vitamin) {
      final picked = _picked.toList()..sort();
      return MarkResult(
        words: [
          for (final i in picked)
            ...LabelMatcher.tokenCandidates(_lines[i].text),
        ],
      );
    }
    final name = _line(_Mark.name);
    final strength = _line(_Mark.strength);
    return MarkResult(
      name: name == null ? null : markedName(name),
      strength: strength == null ? null : markedStrength(strength),
    );
  }

  Color? _color(int i, ColorScheme colors) => widget.vitamin
      ? (_picked.contains(i) ? colors.tertiary : null)
      : switch (_marks[i]) {
          _Mark.name => colors.primary,
          _Mark.strength => colors.secondary,
          null => null,
        };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final result = _result();
    final ready = widget.vitamin
        ? result.words.isNotEmpty
        : result.name != null || result.strength != null;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.markTitle)),
      // Not lazy: the lines under the photo must all exist to be tapped.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.vitamin ? l10n.markHelpWords : l10n.markHelp,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            AspectRatio(
              aspectRatio: widget.photo.size.width / widget.photo.size.height,
              child: LayoutBuilder(
                builder: (context, box) {
                  final scale = box.maxWidth / widget.photo.size.width;
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: Image.file(
                          File(widget.photo.path),
                          fit: BoxFit.fill,
                          errorBuilder: (_, _, _) =>
                              ColoredBox(color: colors.surfaceContainerHighest),
                        ),
                      ),
                      for (final (i, line) in _lines.indexed)
                        Positioned(
                          left: line.box.left * scale,
                          top: line.box.top * scale,
                          width: line.box.width * scale,
                          height: line.box.height * scale,
                          child: GestureDetector(
                            key: Key('box-$i'),
                            onTap: () => _tap(i),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: (_color(i, colors) ?? Colors.white)
                                    .withValues(alpha: 0.25),
                                border: Border.all(
                                  color: _color(i, colors) ?? Colors.white,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            // The same lines as a list, in case a box is hard to tap.
            for (final (i, line) in _lines.indexed)
              ListTile(
                key: Key('line-$i'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.circle,
                  size: 16,
                  color: _color(i, colors) ?? colors.outlineVariant,
                ),
                title: Text(line.text),
                subtitle: switch (_marks[i]) {
                  _Mark.name => Text(l10n.markAsName),
                  _Mark.strength => Text(l10n.markAsStrength),
                  null => null,
                },
                onTap: () => _tap(i),
              ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('markDone'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: ready
                  ? () => Navigator.of(context).pop(_result())
                  : null,
              child: Text(l10n.markDone),
            ),
          ],
        ),
      ),
    );
  }
}
