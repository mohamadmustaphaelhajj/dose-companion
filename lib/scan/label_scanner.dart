import 'dart:io';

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

abstract interface class LabelScanner {
  Future<String?> readLabel();
}

/// Camera photo, then ML Kit's Latin-script reader (English, Turkish and
/// French labels). Nothing leaves the phone, and the photo is deleted as
/// soon as it is read (spec 9.1 step 8).
class MlKitLabelScanner implements LabelScanner {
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
