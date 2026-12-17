import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/benchmarks.dart';
import '../app/providers.dart';
import '../app/today.dart';
import '../l10n/generated/app_localizations.dart';
import '../scan/live_label_reader.dart';

/// How the live bottle check ended.
sealed class LiveCheckOutcome {
  const LiveCheckOutcome();
}

/// The same reading on enough frames in a row (spec 8.1): the right
/// bottle, another strength, or another of the person's medications.
final class LiveFound extends LiveCheckOutcome {
  const LiveFound(this.result);
  final BottleResult result;
}

/// The person chose a single photo instead.
final class LiveUsePhoto extends LiveCheckOutcome {
  const LiveUsePhoto();
}

/// "Camera not working? Log it myself" (spec 10.3 step 4).
final class LiveLogMyself extends LiveCheckOutcome {
  const LiveLogMyself();
}

/// Which camera the bottle check last used on this phone: front or back.
const bottleCameraSetting = 'bottle_camera';

/// No progress for this long offers the one-tap way out (spec 10.3, 17).
const liveCheckTimeout = Duration(seconds: 8);

/// The live camera at dose time (spec 10.3 step 1): no shutter, every frame
/// read, and a reading counts only once it repeats on consecutive frames.
/// The camera stops as soon as the screen closes or the app goes to the
/// background (spec 15).
class LiveBottleScreen extends ConsumerStatefulWidget {
  const LiveBottleScreen({
    super.key,
    required this.entry,
    required this.session,
    required this.front,
  });

  final TodayEntry entry;

  /// Already open, so a camera that can't start never shows this screen.
  final LiveLabelSession session;
  final bool front;

  @override
  ConsumerState<LiveBottleScreen> createState() => _LiveBottleScreenState();
}

class _LiveBottleScreenState extends ConsumerState<LiveBottleScreen>
    with WidgetsBindingObserver {
  LiveLabelSession? _session;
  StreamSubscription<BottleResult>? _readings;
  final _stability = FrameStability<String>();
  Timer? _timer;
  late bool _front = widget.front;
  var _stuck = false;
  var _done = false;
  var _switching = false;
  final _watch = Stopwatch()..start();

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
    final service = ref.read(todayServiceProvider);
    _readings = session.texts
        .asyncMap((text) => service.checkBottle(widget.entry, text))
        .listen(_onReading);
    _restartTimer();
  }

  void _detach() {
    _readings?.cancel();
    _readings = null;
    _session?.close();
    _session = null;
  }

  Future<void> _reopen() async {
    try {
      final session = await ref
          .read(liveLabelReaderProvider)
          .open(front: _front);
      if (!mounted || _done) {
        await session.close();
        return;
      }
      setState(() => _attach(session));
    } on CameraStartException {
      if (mounted && !_done) _finish(const LiveUsePhoto());
    }
  }

  Future<void> _switchCamera() async {
    if (_switching) return;
    setState(() {
      _switching = true;
      _front = !_front;
      _detach();
    });
    await _reopen();
    if (!mounted) return;
    setState(() => _switching = false);
    if (_session != null) {
      await ref
          .read(repositoryProvider)
          .putSetting(bottleCameraSetting, _front ? 'front' : 'back');
    }
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer(liveCheckTimeout, () {
      if (mounted) setState(() => _stuck = true);
    });
  }

  /// Agreeing frames decide; "nothing found" never does (spec 8.1).
  void _onReading(BottleResult result) {
    if (_done) return;
    final key = switch (result) {
      BottleMatched() => 'match',
      BottleDifferentStrength(:final labelStrengths) =>
        'strength:${labelStrengths.join(',')}',
      BottleOtherItem(:final item) => 'other:${item.id}',
      BottleNotConfirmed() => 'none',
    };
    if (_stability.add(key) != null && key != 'none') {
      Benchmarks.bottleChecks.add(_watch.elapsed);
      _finish(LiveFound(result));
    }
  }

  void _finish(LiveCheckOutcome outcome) {
    if (_done) return;
    _done = true;
    _timer?.cancel();
    _detach();
    Navigator.of(context).pop(outcome);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final item = widget.entry.item;
    final name = '${item.displayName} ${item.strengthText ?? ''}'.trim();
    final session = _session;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(l10n.liveTitle),
        actions: [
          if (session?.canSwitch ?? false)
            IconButton(
              key: const Key('liveSwitch'),
              tooltip: l10n.liveSwitch,
              iconSize: 32,
              icon: const Icon(Icons.cameraswitch_outlined),
              onPressed: _switchCamera,
            ),
        ],
      ),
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
                      _stuck ? l10n.liveStuck : l10n.liveHold(name),
                      key: Key(_stuck ? 'liveStuck' : 'liveHold'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (!_stuck) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text(l10n.liveReading)),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (_stuck) ...[
                      FilledButton(
                        key: const Key('liveKeepTrying'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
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
                      key: const Key('livePhoto'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: () => _finish(const LiveUsePhoto()),
                      child: Text(l10n.livePhoto),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      key: const Key('liveLogMyself'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                      onPressed: () => _finish(const LiveLogMyself()),
                      child: Text(l10n.liveLogMyself),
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
