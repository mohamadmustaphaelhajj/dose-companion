import 'dart:io';

import 'dart:ui' show Rect, Size;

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

/// One line of text the reader found, and where it is on the photo.
typedef MarkLine = ({String text, Rect box});

/// A photo kept in memory while the person marks lines on it (spec 9.1
/// review, 9.3). [path] is a temporary file; call [dispose] to delete it.
final class MarkablePhoto {
  MarkablePhoto({
    required this.path,
    required this.size,
    required this.lines,
    this.onDispose,
  });

  final String path;

  /// Pixel size of the photo, which the line boxes are measured in.
  final Size size;
  final List<MarkLine> lines;

  /// Deletes the temporary file.
  final Future<void> Function()? onDispose;

  String get text => [for (final l in lines) l.text].join('\n');

  Future<void> dispose() async => onDispose?.call();
}

abstract interface class LabelScanner {
  Future<String?> readLabel();

  /// A photo with each line's place, for marking what is the name or
  /// strength. Null when the person cancels.
  Future<MarkablePhoto?> takeMarkablePhoto();
}

/// Camera photo, then ML Kit's Latin-script reader (English, Turkish and
/// French labels). Nothing leaves the phone, and the photo is deleted as
/// soon as it is read (spec 9.1 step 8).
class MlKitLabelScanner implements LabelScanner {
  @override
  Future<MarkablePhoto?> takeMarkablePhoto() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 2000,
      imageQuality: 90,
    );
    if (photo == null) return null;
    Future<void> delete() async {
      try {
        await File(photo.path).delete();
      } on FileSystemException {
        // Already gone.
      }
    }

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final read = await recognizer.processImage(
        InputImage.fromFilePath(photo.path),
      );
      final image = await decodeImageFromList(
        await File(photo.path).readAsBytes(),
      );
      final size = Size(image.width.toDouble(), image.height.toDouble());
      image.dispose();
      return MarkablePhoto(
        path: photo.path,
        size: size,
        lines: [
          for (final block in read.blocks)
            for (final line in block.lines)
              (text: line.text, box: line.boundingBox),
        ],
        onDispose: delete,
      );
    } on Object catch (e) {
      await delete();
      throw LabelReadException('$e');
    } finally {
      await recognizer.close();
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
