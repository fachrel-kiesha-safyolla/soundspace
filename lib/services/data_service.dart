import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class DataService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==========================================
  // MANAJEMEN KOLEKSI 'places'
  // ==========================================

  /// Stream tempat (studio / toko) khusus untuk Pengusaha (Admin) yang sedang login
  Stream<QuerySnapshot<Map<String, dynamic>>> streamPlacesForOwner(String ownerId) {
    return _firestore
        .collection('places')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots();
  }

  /// Stream tempat aktif khusus untuk Pelanggan (Pencarian)
  Stream<QuerySnapshot<Map<String, dynamic>>> streamActivePlaces({String? category}) {
    Query<Map<String, dynamic>> query = _firestore
        .collection('places')
        .where('isActive', isEqualTo: true);

    if (category != null && category.isNotEmpty) {
      query = query.where('category', isEqualTo: category);
    }

    return query.snapshots();
  }

  /// Tambah data tempat usaha baru oleh Pengusaha
  Future<void> addPlace({
    required String ownerId,
    required String name,
    required String category, // 'studio' atau 'toko'
    required String address,
    required double latitude,
    required double longitude,
    required String phone,
    required String openHours,
    required String priceRange,
    required String description,
    String? imageUrl,
    bool isActive = true,
  }) async {
    final docRef = _firestore.collection('places').doc();
    await docRef.set({
      'id': docRef.id,
      'ownerId': ownerId,
      'name': name.trim(),
      'category': category.trim().toLowerCase(), // 'studio' atau 'toko'
      'address': address.trim(),
      'city': 'Balikpapan',
      'latitude': latitude,
      'longitude': longitude,
      'phone': phone.trim(),
      'openHours': openHours.trim(),
      'priceRange': priceRange.trim(),
      'description': description.trim(),
      'imageUrl': imageUrl ?? '',
      'isActive': isActive,
      'ratingAverage': 0.0,
      'ratingCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Perbarui data tempat usaha oleh Pengusaha
  Future<void> updatePlace({
    required String placeId,
    required String name,
    required String category,
    required String address,
    required double latitude,
    required double longitude,
    required String phone,
    required String openHours,
    required String priceRange,
    required String description,
    required bool isActive,
  }) async {
    await _firestore.collection('places').doc(placeId).update({
      'name': name.trim(),
      'category': category.trim().toLowerCase(),
      'address': address.trim(),
      'latitude': latitude,
      'longitude': longitude,
      'phone': phone.trim(),
      'openHours': openHours.trim(),
      'priceRange': priceRange.trim(),
      'description': description.trim(),
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Ubah status sakelar Tampil/Sembunyi (Buka/Tutup Usaha)
  Future<void> togglePlaceActive(String placeId, bool isActive) async {
    await _firestore.collection('places').doc(placeId).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Hapus tempat usaha milik Pengusaha
  Future<void> deletePlace(String placeId) async {
    await _firestore.collection('places').doc(placeId).delete();
  }

  // ==========================================
  // MANAJEMEN ULASAN & BALASAN ULASAN (REVIEWS & REPLIES)
  // ==========================================

  /// Stream ulasan pengguna untuk suatu tempat (placeId)
  Stream<QuerySnapshot<Map<String, dynamic>>> streamReviews(String placeId) {
    return _firestore
        .collection('reviews')
        .where('targetId', isEqualTo: placeId)
        .snapshots();
  }

  /// Tambah ulasan baru dari Pelanggan
  Future<void> addReview({
    required String placeId,
    required String userId,
    required String userName,
    required double rating,
    required String comment,
  }) async {
    final docRef = _firestore.collection('reviews').doc();
    await docRef.set({
      'id': docRef.id,
      'targetId': placeId,
      'userId': userId,
      'userName': userName.trim().isEmpty ? 'Pelanggan Balikpapan' : userName.trim(),
      'rating': rating,
      'comment': comment.trim(),
      'reply': '',
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _updatePlaceRating(placeId);
  }

  /// Balas ulasan pelanggan oleh Pengusaha
  Future<void> addReplyToReview({
    required String reviewId,
    required String replyText,
  }) async {
    await _firestore.collection('reviews').doc(reviewId).update({
      'reply': replyText.trim(),
      'replyAt': FieldValue.serverTimestamp(),
    });
  }

  /// Hitung ulang dan update ratingAverage & ratingCount di koleksi 'places'
  Future<void> _updatePlaceRating(String placeId) async {
    final reviewsQuery = await _firestore
        .collection('reviews')
        .where('targetId', isEqualTo: placeId)
        .get();

    if (reviewsQuery.docs.isEmpty) {
      await _firestore.collection('places').doc(placeId).update({
        'ratingAverage': 0.0,
        'ratingCount': 0,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return;
    }

    double totalRating = 0;
    for (var doc in reviewsQuery.docs) {
      totalRating += (doc.data()['rating'] as num).toDouble();
    }
    double avgRating = totalRating / reviewsQuery.docs.length;

    await _firestore.collection('places').doc(placeId).update({
      'ratingAverage': double.parse(avgRating.toStringAsFixed(1)),
      'ratingCount': reviewsQuery.docs.length,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ==========================================
  // SEED INITIAL BALIKPAPAN PLACES DATA (HANYA SEKALI SEUMUR HIDUP APLIKASI)
  // ==========================================

  /// Mengisi data sampel Balikpapan hanya sekali menggunakan dokumen metadata 'seeded'
  Future<void> seedInitialBalikpapanData(String systemOwnerId) async {
    try {
      final seedDoc = await _firestore.collection('metadata').doc('initial_seed').get();
      if (!seedDoc.exists) {
        // Sample Studio 1
        await addPlace(
          ownerId: systemOwnerId,
          name: 'SoundWave Studio Balikpapan',
          category: 'studio',
          address: 'Jl. Jend. Sudirman No. 88, Klandasan Ilir, Balikpapan Kota',
          latitude: -1.2653,
          longitude: 116.8312,
          phone: '081255443322',
          openHours: '09.00 - 23.00 WITA',
          priceRange: 'Rp 75.000 / Jam',
          description: 'Ruangan Kedap Suara AC 2 PK, Drum Pearl Export, Amp Marshall JVM, Bass Amp Ampeg',
          isActive: true,
        );

        // Sample Studio 2
        await addPlace(
          ownerId: systemOwnerId,
          name: 'Harmoni Music Studio',
          category: 'studio',
          address: 'Jl. MT Haryono No. 45, Ringroad, Balikpapan Selatan',
          latitude: -1.2405,
          longitude: 116.8521,
          phone: '085288776655',
          openHours: '10.00 - 22.00 WITA',
          priceRange: 'Rp 60.000 / Jam',
          description: 'Sound System Yamaha, Double Pedal Tama, Mic Shure SM58, Gitar Fender Stratocaster',
          isActive: true,
        );

        // Sample Toko 1
        await addPlace(
          ownerId: systemOwnerId,
          name: 'Balikpapan Music Center',
          category: 'toko',
          address: 'Jl. Ahmad Yani No. 12, Gunungsari Ulu, Balikpapan Tengah',
          latitude: -1.2588,
          longitude: 116.8400,
          phone: '081399887711',
          openHours: '08.00 - 20.00 WITA',
          priceRange: 'Rp 500.000 - Rp 15.000.000',
          description: 'Penjualan Gitar Akustik/Elektrik Yamaha Original, Keyboard Roland, Drum, Senar, & Aksesoris Musik',
          isActive: true,
        );

        // Sample Toko 2
        await addPlace(
          ownerId: systemOwnerId,
          name: 'Borneo Sound & Instrument',
          category: 'toko',
          address: 'Jl. Soekarno Hatta Km. 3.5, Balikpapan Utara',
          latitude: -1.2210,
          longitude: 116.8650,
          phone: '082144332211',
          openHours: '09.00 - 21.00 WITA',
          priceRange: 'Rp 1.000.000 - Rp 25.000.000',
          description: 'Toko Alat Musik Terlengkap di Balikpapan: Synthesizer Roland, Sound System Profesional, Garansi Resmi',
          isActive: true,
        );

        // Tandai bahwa seeding sudah dilakukan agar tidak melakukan re-seed otomatis jika tempat dihapus
        await _firestore.collection('metadata').doc('initial_seed').set({
          'seededAt': FieldValue.serverTimestamp(),
          'status': 'completed',
        });
      }
    } catch (e) {
      debugPrint('Info seeding places data: $e');
    }
  }
}
