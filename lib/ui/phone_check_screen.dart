import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/benchmarks.dart';
import '../app/providers.dart';
import '../scan/live_label_reader.dart';

/// How long the camera test runs.
const cameraTestLength = Duration(seconds: 10);

/// One measured step against its spec 17 target.
final class Measure {
  const Measure(this.name, this.value, this.target, this.ok);
  final String name;

  /// What was measured, or null when not measured yet.
  final String? value;
  final String target;
  final bool? ok;

  String get line =>
      '$name: ${value ?? 'not measured'} (target $target)'
      '${ok == null
          ? ''
          : ok!
          ? ' OK'
          : ' SLOW'}';
}

/// The phone check (spec 17 benchmark harness): measures this phone against
/// the performance targets, for the owner to read out or copy when testing.
/// Developer screen, so English only. Nothing is saved or sent; "Copy
/// results" only puts the numbers on the clipboard.
class PhoneCheckScreen extends ConsumerStatefulWidget {
  const PhoneCheckScreen({super.key});

  @override
  ConsumerState<PhoneCheckScreen> createState() => _PhoneCheckScreenState();
}

class _PhoneCheckScreenState extends ConsumerState<PhoneCheckScreen> {
  LiveLabelSession? _session;
  Timer? _timer;
  String? _cameraProblem;
  Duration? _cameraStart;
  double? _fps;
  double? _readsPerSecond;
  Duration? _readEach;
  Duration? _write;
  LiveStats? _stats;
  var _testing = false;

  @override
  void dispose() {
    _timer?.cancel();
    _session?.close();
    super.dispose();
  }

  Future<void> _testCamera() async {
    setState(() {
      _testing = true;
      _cameraProblem = null;
    });
    final starting = Stopwatch()..start();
    try {
      final session = await ref
          .read(liveLabelReaderProvider)
          .open(front: false);
      if (!mounted) {
        await session.close();
        return;
      }
      final start = starting.elapsed;
      setState(() {
        _session = session;
        _cameraStart = start;
      });
      _timer = Timer(cameraTestLength, _endCameraTest);
    } on CameraStartException catch (e) {
      if (!mounted) return;
      setState(() {
        _testing = false;
        _cameraProblem = e.problem == CameraProblem.denied
            ? 'Camera access is off for this app.'
            : 'The camera did not start.';
      });
    }
  }

  void _endCameraTest() {
    final session = _session;
    if (session == null || !mounted) return;
    final stats = session.stats;
    final seconds = cameraTestLength.inSeconds;
    setState(() {
      _fps = stats.framesSeen / seconds;
      _readsPerSecond = stats.framesRead / seconds;
      _readEach = stats.framesRead == 0
          ? null
          : stats.readTime ~/ stats.framesRead;
      _stats = stats;
      _session = null;
      _testing = false;
    });
    session.close();
  }

  /// Median of 20 small writes to the phone's own database: the same kind
  /// of write that records a dose, without adding to the dose journal.
  Future<void> _testWrite() async {
    final repo = ref.read(repositoryProvider);
    final times = <Duration>[];
    for (var i = 0; i < 20; i++) {
      final watch = Stopwatch()..start();
      await repo.putSetting('phone_check', '$i');
      times.add(watch.elapsed);
    }
    if (mounted) setState(() => _write = median(times));
  }

  static String _s(Duration d) =>
      '${(d.inMilliseconds / 1000).toStringAsFixed(2)} s';
  static String _ms(Duration d) => '${d.inMilliseconds} ms';

  List<Measure> _measures() {
    final cold = Benchmarks.coldStart;
    final camera = _cameraStart ?? median(Benchmarks.cameraStarts);
    final bottle = median(Benchmarks.bottleChecks);
    return [
      Measure(
        'App start to first screen',
        cold == null ? null : _s(cold),
        '≤ 2.0 s',
        cold == null ? null : cold <= const Duration(seconds: 2),
      ),
      Measure(
        'Camera start',
        camera == null ? null : _s(camera),
        '≤ 1.0 s',
        camera == null ? null : camera <= const Duration(seconds: 1),
      ),
      Measure(
        'Camera frames',
        _fps == null ? null : '${_fps!.toStringAsFixed(1)} per second',
        '≥ 15 per second',
        _fps == null ? null : _fps! >= 15,
      ),
      Measure(
        'Label reads',
        _readsPerSecond == null
            ? null
            : '${_readsPerSecond!.toStringAsFixed(1)} per second'
                  '${_readEach == null ? '' : ', ${_ms(_readEach!)} each'}',
        '≥ 1 per second',
        _readsPerSecond == null ? null : _readsPerSecond! >= 1,
      ),
      Measure(
        'Bottle checks this run (${Benchmarks.bottleChecks.length})',
        bottle == null ? null : _s(bottle),
        '≤ 2 s',
        bottle == null ? null : bottle <= const Duration(seconds: 2),
      ),
      // Why a label isn't read, for testing on a phone.
      Measure(
        'Frames the reader could not take',
        _stats == null ? null : '${_stats!.framesUnusable}',
        '0',
        _stats == null ? null : _stats!.framesUnusable == 0,
      ),
      Measure(
        'Reader errors',
        _stats == null
            ? null
            : '${_stats!.errors}'
                  '${_stats!.lastError == null ? '' : ' (${_stats!.lastError})'}',
        '0',
        _stats == null ? null : _stats!.errors == 0,
      ),
      Measure(
        'Letters in the last text read',
        _stats == null ? null : '${_stats!.lastTextLength}',
        'more than 0 when pointed at a label',
        _stats == null ? null : _stats!.lastTextLength > 0,
      ),
      Measure(
        'Saving on the phone',
        _write == null ? null : _ms(_write!),
        '≤ 100 ms',
        _write == null ? null : _write! <= const Duration(milliseconds: 100),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final measures = _measures();
    final session = _session;
    return Scaffold(
      appBar: AppBar(title: const Text('Phone check')),
      // Not lazy: a short page, and every row stays built for copying.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Measures this phone against the app\'s speed targets. '
              'Nothing is saved or sent.',
            ),
            const SizedBox(height: 16),
            for (final (i, m) in measures.indexed)
              ListTile(
                key: Key('measure-$i'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(switch (m.ok) {
                  null => Icons.remove,
                  true => Icons.check_circle_outline,
                  false => Icons.warning_amber_outlined,
                }),
                title: Text(m.name),
                subtitle: Text(
                  '${m.value ?? 'Not measured yet'} · target ${m.target}',
                ),
              ),
            if (_cameraProblem case final problem?)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(problem, key: const Key('cameraProblem')),
              ),
            if (session != null)
              SizedBox(height: 240, child: Center(child: session.preview())),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('testCamera'),
              onPressed: _testing ? null : _testCamera,
              child: Text(
                _testing
                    ? 'Point at any label… (10 seconds)'
                    : 'Test the camera (10 seconds)',
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('testWrite'),
              onPressed: _testWrite,
              child: const Text('Test saving'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('copyResults'),
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(
                    text: [
                      'Dose Companion phone check',
                      for (final m in measures) m.line,
                    ].join('\n'),
                  ),
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(const SnackBar(content: Text('Copied')));
                }
              },
              child: const Text('Copy results'),
            ),
          ],
        ),
      ),
    );
  }
}
