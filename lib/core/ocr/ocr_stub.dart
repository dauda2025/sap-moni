/// Web/desktop fallback: OCR is not supported here.
const bool platformSupported = false;

/// Returns null because no OCR engine exists on this platform.
Future<String?> extractText(String imagePath) async => null;
