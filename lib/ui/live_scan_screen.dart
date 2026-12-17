import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../scan/live_label_reader.dart';
import 'live_bottle_screen.dart' show liveCheckTimeout;

/// How the live setup scan ended.
sealed class LiveScanOutcome {
  const LiveScanOutcome();
}

/// Text of a frame whose reading repeated on consecutive frames.
final class LiveScanText extends LiveScanOutcome {
  const LiveScanText(this.text);
  final String text;
}

/// The person asked for a single photo instead.
final class LiveScanPhoto extends LiveScanOutcome {
  const LiveScanPhoto();
}

/// What a frame's text says, for comparing frames. Prescriptions: the name
/// and strength the parser finds (both needed). Vitamins: the words that
/// could be tapped (at least two). Null: nothing usable yet.
String? scanReading(String text, {required bool vitamin}) {
  if (vitamin) {
    final words = LabelMatcher.tokenCandidates(text);
    return words.length < 2 ? null : (words.toList()..sort()).join('|');
  }
  final draft = LabelParser.parse(text);
  final name = draft.name;
  final strength = draft.strength;
  if (name == null || strength == null) return null;
  return '${name.toLowerCase()}|$strength';
}

/// Live camera for "Scan the label" (spec 9.1 step 1: continuous reading,
/// no shutter needed but allowed). A frame counts once the same reading
/// comes on two frames in a row, so one tilted or glared frame can't fill
/// the form with a misread. Frames are never saved.
class LiveScanScreen extends ConsumerStatefulWidget {
  const LiveScanScreen({
    super.key,
    required this.session,
    required this.vitamin,
  });

  final LiveLabelSession session;
  final bool vitamin;

  @override
  ConsumerState<LiveScanScreen> createState() => _LiveScanScreenState();
}

class _LiveScanScreenState extends ConsumerState<LiveScanScreen>
    with WidgetsBindingObserver {
  LiveLabelSession? _session;
  StreamSubscription<String>? _texts;
  final _stability = FrameStability<String>();
  Timer? _timer;
  var _stuck = false;
  var _done = false;

  /// The latest frame with any reading, for "Use what you see".
  String? _lastUseful;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _attach(widget.session);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _detach();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_session == null && !_done) _reopen();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _detach();
      if (mounted) setState(() {});
    }
  }

  void _attach(LiveLabelSession session) {
    _session = session;
    _stability.reset();
    _texts = session.texts.listen(_onText);
    _restartTimer();
  }

  void _detach() {
    _texts?.cancel();
    _texts = null;
    _session?.close();
    _session = null;
  }

  Future<void> _reopen() async {
    try {
      final session = await ref
          .read(liveLabelReaderProvider)
          .open(front: false);
      if (!mounted || _done) {
        await session.close();
        return;
      }
      setState(() => _attach(session));
    } on CameraStartException {
      if (mounted && !_done) _finish(const LiveScanPhoto());
    }
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer(liveCheckTimeout, () {
      if (mounted) setState(() => _stuck = true);
    });
  }

  void _onText(String text) {
    if (_done) return;
    final reading = scanReading(text, vitamin: widget.vitamin);
    if (reading != null && _lastUseful == null) {
      setState(() => _lastUseful = text);
    } else if (reading != null) {
      _lastUseful = text;
    }
    if (_stability.add(reading ?? '') != null && reading != null) {
      _finish(LiveScanText(text));
    }
  }

  void _finish(LiveScanOutcome outcome) {
    if (_done) return;
    _done = true;
    _timer?.cancel();
    _detach();
    Navigator.of(context).pop(outcome);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = _session;
    final lastUseful = _lastUseful;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: Text(l10n.scanLabel)),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: session == null
                  ? const CircularProgressIndicator()
                  : session.preview(),
            ),
          ),
          Material(
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _stuck ? l10n.liveStuck : l10n.liveScanHold,
                      key: Key(_stuck ? 'scanStuck' : 'scanHold'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    if (lastUseful != null) ...[
                      FilledButton(
                        key: const Key('scanUseView'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                        ),
                        onPressed: () => _finish(LiveScanText(lastUseful)),
                        child: Text(l10n.liveScanUse),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (_stuck) ...[
                      OutlinedButton(
                        key: const Key('scanKeepTrying'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: () {
                          setState(() => _stuck = false);
                          _restartTimer();
                        },
                        child: Text(l10n.liveKeepTrying),
                      ),
                      const SizedBox(height: 8),
                    ],
                    OutlinedButton(
                      key: const Key('scanPhoto'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: () => _finish(const LiveScanPhoto()),
                      child: Text(l10n.livePhoto),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
