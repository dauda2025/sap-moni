import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Computes a 64-bit average-hash (aHash) of [bytes] as a 64-char binary
/// string. Returns an empty string when the bytes are not a decodable image.
///
/// Two near-identical screenshots (e.g. one re-posted or lightly cropped)
/// differ in only a few bits, detectable with [hammingDistance].
String perceptualHash(Uint8List bytes) {
  final img.Image? decoded = img.decodeImage(bytes);
  if (decoded == null) {
    return '';
  }
  final img.Image small = img.copyResize(
    decoded,
    width: 8,
    height: 8,
    interpolation: img.Interpolation.average,
  );
  final List<int> grey = <int>[];
  for (int y = 0; y < 8; y++) {
    for (int x = 0; x < 8; x++) {
      final img.Pixel pixel = small.getPixel(x, y);
      grey.add((pixel.r * 0.299 + pixel.g * 0.587 + pixel.b * 0.114).round());
    }
  }
  final int sum = grey.fold<int>(0, (int total, int value) => total + value);
  final double average = sum / grey.length;
  final StringBuffer bits = StringBuffer();
  for (final int value in grey) {
    bits.write(value >= average ? '1' : '0');
  }
  return bits.toString();
}

/// Number of differing bits between two equal-length binary hashes.
/// Returns a large number for incomparable hashes.
int hammingDistance(String a, String b) {
  if (a.length != b.length || a.isEmpty) {
    return 64;
  }
  int distance = 0;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      distance++;
    }
  }
  return distance;
}
