import 'package:cloud_firestore/cloud_firestore.dart';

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

  /// Stream tempat aktif khusus untuk Pelanggan (Pencarian) - Dimulai kosong jika belum ada yang mendaftarkan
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

  /// Dikosongkan sesuai permintaan agar data studio & toko dimulai kosong
  Future<void> seedInitialBalikpapanData(String systemOwnerId) async {
    // Dikosongkan agar daftar tempat musik dimulai bersih/kosong
  }
}
