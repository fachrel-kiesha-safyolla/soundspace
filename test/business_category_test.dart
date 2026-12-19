import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:soundspace/utils/business_category.dart';
import 'package:soundspace/utils/business_image.dart';

void main() {
  test('keeps custom business categories readable', () {
    expect(displayBusinessCategory('Kuliner'), 'Kuliner');
    expect(displayBusinessCategory(' Salon Kecantikan '), 'Salon Kecantikan');
  });

  test('continues displaying legacy music categories', () {
    expect(displayBusinessCategory('studio'), 'Studio Musik');
    expect(displayBusinessCategory('toko'), 'Toko Alat Musik');
  });

  test('provides fixed business category choices', () {
    expect(businessCategories, contains('Kuliner'));
    expect(businessCategories, contains('Studio Musik'));
    expect(businessCategories, contains('Lainnya'));
  });

  test('encodes and decodes business images for Firestore', () {
    final image = Uint8List.fromList([0, 1, 2, 255]);

    expect(decodeBusinessImage(encodeBusinessImage(image)), image);
    expect(decodeBusinessImage(''), isNull);
  });
}
