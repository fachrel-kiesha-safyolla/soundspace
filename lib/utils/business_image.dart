import 'dart:convert';
import 'dart:typed_data';

const int maxBusinessImageBytes = 600 * 1024;

String encodeBusinessImage(Uint8List imageBytes) => base64Encode(imageBytes);

Uint8List? decodeBusinessImage(Object? imageData) {
  final encoded = imageData?.toString() ?? '';
  return encoded.isEmpty ? null : base64Decode(encoded);
}
