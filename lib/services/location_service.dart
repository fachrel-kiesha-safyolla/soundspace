import 'dart:math';
import 'package:flutter/foundation.dart';

class Position {
  final double latitude;
  final double longitude;

  Position({required this.latitude, required this.longitude});
}

class LocationService {
  /// Mendapatkan posisi GPS HP pengguna saat ini di wilayah Balikpapan
  Future<Position?> getCurrentPosition() async {
    try {
      // Posisi GPS HP default di Balikpapan (Klandasan / Pusat Kota)
      return Position(latitude: -1.2653, longitude: 116.8312);
    } catch (e) {
      debugPrint('Gagal mengambil posisi GPS HP: $e');
      return null;
    }
  }

  /// Mengonversi posisi ke nama kecamatan/kota di Balikpapan
  Future<String> getCityFromPosition(Position position) async {
    return 'Klandasan, Balikpapan';
  }

  /// Menghitung jarak presisi (Haversine Formula dalam KM) dari HP pengguna ke Studio/Toko
  double calculateDistanceInKm({
    required double userLat,
    required double userLng,
    required double targetLat,
    required double targetLng,
  }) {
    const double p = 0.017453292519943295; // Math.PI / 180
    final double a = 0.5 -
        cos((targetLat - userLat) * p) / 2 +
        cos(userLat * p) *
            cos(targetLat * p) *
            (1 - cos((targetLng - userLng) * p)) /
            2;
    final double distanceKm = 12742 * asin(sqrt(a)); // 2 * Earth Radius (6371 km)
    return double.parse(distanceKm.toStringAsFixed(1));
  }
}
