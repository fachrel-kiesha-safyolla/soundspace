import 'package:flutter_test/flutter_test.dart';
import 'package:soundspace/services/location_service.dart';

void main() {
  final locationService = LocationService();

  test('distance is zero when coordinates are the same', () {
    expect(
      locationService.calculateDistanceInKm(
        userLat: -1.2653,
        userLng: 116.8312,
        targetLat: -1.2653,
        targetLng: 116.8312,
      ),
      0,
    );
  });

  test('distance is calculated between different coordinates', () {
    final distance = locationService.calculateDistanceInKm(
      userLat: 0,
      userLng: 0,
      targetLat: 1,
      targetLng: 0,
    );

    expect(distance, closeTo(111.2, 0.2));
  });
}
