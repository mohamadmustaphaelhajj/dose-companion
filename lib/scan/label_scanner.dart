import 'dart:io';

import 'dart:ui' as ui;
import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter/painting.dart' show decodeImageFromList;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

/// Reads the text on a medication label, on the phone (spec 9.1 step 2).
/// Returns null when the person cancels.
/// The phone couldn't read the photo; [detail] says why, for testing.
final class LabelReadException implements Exception {
  const LabelReadException(this.detail);
  final String detail;

  @override
  String toString() => detail;
}

/// A photo kept in memory while the person highlights the name, strength
/// or a vitamin's words on it (spec 9.1 review). [path] is a temporary file;
/// call [dispose] to delete it.
final class LabelPhoto {
  LabelPhoto({required this.path, required this.size, this.onDispose});

  final String path;

  /// Pixel size of the photo as shown, which highlighted areas use.
  final Size size;

  /// Deletes the temporary file.
  final Future<void> Function()? onDispose;

  Future<void> dispose() async => onDispose?.call();
}

/// The part of the photo to read for a highlighted [area]: a little wider,
/// so letters cut by the finger are whole, and inside the photo.
Rect areaToRead(Rect area, Size photo) {
  final pad = 0.08 * area.shortestSide.clamp(24, 400).toDouble();
  return area.inflate(pad).intersect(Offset.zero & photo);
}

/// How much to enlarge the cut-out area before reading it: small text is
/// read better larger, up to 4 times, and never shrunk.
double areaScale(Size area) => (1600 / area.longestSide).clamp(1, 4).toDouble();

abstract interface class LabelScanner {
  Future<String?> readLabel();

  /// A photo to highlight on. Null when the person cancels.
  Future<LabelPhoto?> takePhoto();

  /// Reads only the highlighted [area] of [photo] (in photo pixels),
  /// enlarged. Empty when nothing is there.
  Future<String> readArea(LabelPhoto photo, Rect area);
}

/// Camera photo, then ML Kit's Latin-script reader (English, Turkish and
/// French labels). Nothing leaves the phone, and the photo is deleted as
/// soon as it is read (spec 9.1 step 8).
class MlKitLabelScanner implements LabelScanner {
  @override
  Future<LabelPhoto?> takePhoto() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 2000,
      imageQuality: 90,
    );
    if (photo == null) return null;
    Future<void> delete() => _delete(photo.path);
    try {
      final image = await decodeImageFromList(
        await File(photo.path).readAsBytes(),
      );
      final size = Size(image.width.toDouble(), image.height.toDouble());
      image.dispose();
      return LabelPhoto(path: photo.path, size: size, onDispose: delete);
    } on Object catch (e) {
      await delete();
      throw LabelReadException('$e');
    }
  }

  @override
  Future<String> readArea(LabelPhoto photo, Rect area) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    final cropPath =
        '${Directory.systemTemp.path}/area-'
        '${DateTime.now().microsecondsSinceEpoch}.png';
    ui.Image? image;
    ui.Image? crop;
    try {
      // Flutter's decoder turns the photo upright the same way it is shown.
      image = await decodeImageFromList(await File(photo.path).readAsBytes());
      final src = areaToRead(
        area,
        Size(image.width.toDouble(), image.height.toDouble()),
      );
      if (src.isEmpty) return '';
      final scale = areaScale(src.size);
      final width = (src.width * scale).round();
      final height = (src.height * scale).round();
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawImageRect(
        image,
        src,
        Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        ui.Paint()..filterQuality = ui.FilterQuality.high,
      );
      crop = await recorder.endRecording().toImage(width, height);
      final png = await crop.toByteData(format: ui.ImageByteFormat.png);
      await File(cropPath).writeAsBytes(png!.buffer.asUint8List());
      final read = await recognizer.processImage(
        InputImage.fromFilePath(cropPath),
      );
      final text = read.text.trim();
      if (text.isNotEmpty) return text;
      // The cut-out read nothing: fall back to the words of the whole photo
      // that sit inside the area.
      final whole = await recognizer.processImage(
        InputImage.fromFilePath(photo.path),
      );
      return [
        for (final block in whole.blocks)
          for (final line in block.lines)
            for (final word in line.elements)
              if (src.contains(word.boundingBox.center)) word.text,
      ].join(' ');
    } on Object catch (e) {
      throw LabelReadException('$e');
    } finally {
      image?.dispose();
      crop?.dispose();
      await recognizer.close();
      await _delete(cropPath);
    }
  }

  static Future<void> _delete(String path) async {
    try {
      await File(path).delete();
    } on FileSystemException {
      // Already gone.
    }
  }

  @override
  Future<String?> readLabel() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 2000,
      imageQuality: 90,
    );
    if (photo == null) return null;
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final text = await recognizer.processImage(
        InputImage.fromFilePath(photo.path),
      );
      return text.text;
    } on Object catch (e) {
      throw LabelReadException('$e');
    } finally {
      await recognizer.close();
      try {
        await File(photo.path).delete();
      } on FileSystemException {
        // Already gone; nothing to keep either way.
      }
    }
  }
}
