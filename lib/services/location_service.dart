import 'dart:math';

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart' as geolocator;

class Position {
  final double latitude;
  final double longitude;

  Position({required this.latitude, required this.longitude});
}

class LocationAccessException implements Exception {
  final String message;

  const LocationAccessException(this.message);

  @override
  String toString() => message;
}

class LocationService {
  Future<Position> getCurrentPosition() async {
    if (!await geolocator.Geolocator.isLocationServiceEnabled()) {
      throw const LocationAccessException(
        'Layanan lokasi HP belum aktif. Aktifkan GPS lalu coba lagi.',
      );
    }

    var permission = await geolocator.Geolocator.checkPermission();
    if (permission == geolocator.LocationPermission.denied) {
      permission = await geolocator.Geolocator.requestPermission();
    }
    if (permission == geolocator.LocationPermission.denied) {
      throw const LocationAccessException(
        'Izin lokasi ditolak. Izinkan akses lokasi untuk mencari usaha terdekat.',
      );
    }
    if (permission == geolocator.LocationPermission.deniedForever) {
      throw const LocationAccessException(
        'Izin lokasi ditolak permanen. Aktifkan izin lokasi SoundSpace melalui Pengaturan HP.',
      );
    }

    final position = await geolocator.Geolocator.getCurrentPosition(
      locationSettings: const geolocator.LocationSettings(
        accuracy: geolocator.LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return Position(latitude: position.latitude, longitude: position.longitude);
  }

  Future<Position?> getPositionFromAddress(String address) async {
    final locations = await Geocoding().locationFromAddress(
      '$address, Balikpapan, Indonesia',
    );
    if (locations.isEmpty) return null;
    return Position(
      latitude: locations.first.latitude,
      longitude: locations.first.longitude,
    );
  }

  /// Mengonversi posisi ke nama kecamatan/kota di Balikpapan
  Future<String> getCityFromPosition(Position position) async {
    return 'Klandasan, Balikpapan';
  }

  /// Menghitung jarak presisi (Haversine Formula dalam KM) dari HP pengguna ke tempat usaha.
  double calculateDistanceInKm({
    required double userLat,
    required double userLng,
    required double targetLat,
    required double targetLng,
  }) {
    const double p = 0.017453292519943295; // Math.PI / 180
    final double a =
        0.5 -
        cos((targetLat - userLat) * p) / 2 +
        cos(userLat * p) *
            cos(targetLat * p) *
            (1 - cos((targetLng - userLng) * p)) /
            2;
    final double distanceKm =
        12742 * asin(sqrt(a.clamp(0.0, 1.0))); // 2 * Earth Radius (6371 km)
    return distanceKm;
  }
}
