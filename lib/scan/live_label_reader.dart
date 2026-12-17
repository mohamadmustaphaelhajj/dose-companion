import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:flutter/widgets.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Why the live camera could not start.
enum CameraProblem {
  /// The person refused camera access (now or earlier).
  denied,

  /// No camera, or it failed to start.
  unavailable,
}

final class CameraStartException implements Exception {
  const CameraStartException(this.problem);
  final CameraProblem problem;

  @override
  String toString() => 'CameraStartException($problem)';
}

/// Live label reading for the dose-time bottle check (spec 10.3 step 1):
/// the camera runs and every frame's text is read on the phone, with no
/// shutter press. Frames stay in memory; nothing is saved or uploaded
/// (spec 11, 15).
abstract interface class LiveLabelReader {
  /// Starts the camera. Throws [CameraStartException] when it can't.
  Future<LiveLabelSession> open({required bool front});
}

/// Counts for the phone check screen (spec 17): frames the camera
/// delivered, frames read, and the time spent reading them.
final class LiveStats {
  var framesSeen = 0;
  var framesRead = 0;
  var readTime = Duration.zero;

  /// Frames in a form the reader can't take (format or rotation).
  var framesUnusable = 0;

  /// Frames the reader failed on, and the last failure.
  var errors = 0;
  String? lastError;

  /// Characters in the most recent text read (the text itself isn't kept).
  var lastTextLength = 0;
}

abstract interface class LiveLabelSession {
  /// Running counts since the session opened.
  LiveStats get stats;

  /// The text read from each processed frame, in order.
  Stream<String> get texts;

  /// Whether the phone has a camera on the other side to switch to.
  bool get canSwitch;

  /// What the camera sees.
  Widget preview();

  /// Stops the camera and the reader.
  Future<void> close();
}

/// The `camera` plugin streaming frames into ML Kit's Latin-script reader.
/// One frame is read at a time; frames that arrive meanwhile are dropped.
class MlKitLiveLabelReader implements LiveLabelReader {
  @override
  Future<LiveLabelSession> open({required bool front}) async {
    final List<CameraDescription> cameras;
    try {
      cameras = await availableCameras();
    } on CameraException catch (e) {
      throw CameraStartException(_problemOf(e));
    }
    if (cameras.isEmpty) {
      throw const CameraStartException(CameraProblem.unavailable);
    }
    final wanted = front ? CameraLensDirection.front : CameraLensDirection.back;
    final camera = cameras.firstWhere(
      (c) => c.lensDirection == wanted,
      orElse: () => cameras.first,
    );
    final controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );
    try {
      await controller.initialize();
    } on CameraException catch (e) {
      await controller.dispose();
      throw CameraStartException(_problemOf(e));
    }
    final session = _MlKitSession(
      controller,
      camera,
      canSwitch: cameras.any((c) => c.lensDirection != camera.lensDirection),
    );
    await session.start();
    return session;
  }

  static CameraProblem _problemOf(CameraException e) => switch (e.code) {
    'CameraAccessDenied' ||
    'CameraAccessDeniedWithoutPrompt' ||
    'CameraAccessRestricted' => CameraProblem.denied,
    _ => CameraProblem.unavailable,
  };
}

class _MlKitSession implements LiveLabelSession {
  _MlKitSession(this._controller, this._camera, {required this.canSwitch});

  final CameraController _controller;
  final CameraDescription _camera;
  final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  final _texts = StreamController<String>.broadcast();
  var _busy = false;
  var _closed = false;

  @override
  final stats = LiveStats();

  @override
  final bool canSwitch;

  @override
  Stream<String> get texts => _texts.stream;

  Future<void> start() => _controller.startImageStream(_onFrame);

  Future<void> _onFrame(CameraImage image) async {
    stats.framesSeen++;
    if (_busy || _closed) return;
    final input = _inputImage(image);
    if (input == null) {
      stats.framesUnusable++;
      return;
    }
    _busy = true;
    final watch = Stopwatch()..start();
    try {
      final text = await _recognizer.processImage(input);
      stats
        ..framesRead += 1
        ..readTime += watch.elapsed
        ..lastTextLength = text.text.length;
      if (!_closed) _texts.add(text.text);
    } on Object catch (e) {
      // One unreadable frame; the next one gets its turn. Counted for the
      // phone check.
      stats
        ..errors += 1
        ..lastError = '$e';
    } finally {
      _busy = false;
    }
  }

  static const _degrees = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  /// A camera frame in the form ML Kit reads: NV21 on Android, BGRA on
  /// iOS, one plane, turned the way the person holds the phone.
  InputImage? _inputImage(CameraImage image) {
    final sensor = _camera.sensorOrientation;
    InputImageRotation? rotation;
    if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(sensor);
    } else {
      final device = _degrees[_controller.value.deviceOrientation];
      if (device == null) return null;
      final degrees = _camera.lensDirection == CameraLensDirection.front
          ? (sensor + device) % 360
          : (sensor - device + 360) % 360;
      rotation = InputImageRotationValue.fromRawValue(degrees);
    }
    if (rotation == null) return null;
    final format = InputImageFormatValue.fromRawValue(image.format.raw as int);
    final expected = Platform.isAndroid
        ? InputImageFormat.nv21
        : InputImageFormat.bgra8888;
    if (format != expected || image.planes.length != 1) return null;
    final plane = image.planes.single;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format!,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  @override
  Widget preview() => CameraPreview(_controller);

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      if (_controller.value.isStreamingImages) {
        await _controller.stopImageStream();
      }
    } on CameraException {
      // Already stopped.
    }
    await _controller.dispose();
    await _recognizer.close();
    await _texts.close();
  }
}
