import 'package:flutter/foundation.dart';

import 'ocr_stub.dart' if (dart.library.io) 'ocr_mobile.dart' as impl;

/// Reads text from proof screenshots so the mission code and views count can
/// be checked automatically. Uses Google ML Kit on Android/iOS; unavailable
/// (returns null) on web and desktop, where proofs fall back to manual review.
abstract final class ProofOcr {
  /// Whether OCR can run on this device.
  static bool get isAvailable =>
      !kIsWeb &&
      impl.platformSupported &&
      (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  /// Extracts all text from the image at [imagePath], or null when OCR is
  /// unavailable or failed.
  static Future<String?> extractText(String imagePath) async {
    if (!isAvailable) {
      return null;
    }
    try {
      return await impl.extractText(imagePath);
    } catch (_) {
      return null;
    }
  }
}
