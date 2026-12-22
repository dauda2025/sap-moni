import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// ML Kit OCR is available on Android and iOS (runtime-gated upstream).
const bool platformSupported = true;

/// Extracts all text from the image at [imagePath] using ML Kit.
Future<String?> extractText(String imagePath) async {
  final TextRecognizer recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final InputImage input = InputImage.fromFilePath(imagePath);
    final RecognizedText result = await recognizer.processImage(input);
    return result.text;
  } finally {
    await recognizer.close();
  }
}
