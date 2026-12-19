import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/business_image.dart';

class DataService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==========================================
  // MANAJEMEN KOLEKSI 'places'
  // ==========================================

  /// Stream tempat usaha khusus untuk Pengusaha (Admin) yang sedang login
  Stream<QuerySnapshot<Map<String, dynamic>>> streamPlacesForOwner(
    String ownerId,
  ) {
    return _firestore
        .collection('places')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots();
  }

  /// Stream tempat aktif khusus untuk Pelanggan (Tanpa Multiple Where agar tidak butuh Firestore Composite Index)
  Stream<QuerySnapshot<Map<String, dynamic>>> streamActivePlaces() {
    return _firestore
        .collection('places')
        .where('isActive', isEqualTo: true)
        .snapshots();
  }

  /// Tambah data tempat usaha baru oleh Pengusaha
  Future<void> addPlace({
    required String ownerId,
    required String name,
    required String category,
    required String address,
    required double latitude,
    required double longitude,
    required String phone,
    required String openHours,
    required String priceRange,
    required String description,
    Uint8List? imageBytes,
    String? imageUrl,
    bool isActive = true,
  }) async {
    final docRef = _firestore.collection('places').doc();
    await docRef.set({
      'id': docRef.id,
      'ownerId': ownerId,
      'name': name.trim(),
      'category': category.trim(),
      'address': address.trim(),
      'city': 'Balikpapan',
      'latitude': latitude,
      'longitude': longitude,
      'phone': phone.trim(),
      'openHours': openHours.trim(),
      'priceRange': priceRange.trim(),
      'description': description.trim(),
      'imageBase64': imageBytes == null ? '' : encodeBusinessImage(imageBytes),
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
    Uint8List? imageBytes,
  }) async {
    final updates = <String, dynamic>{
      'name': name.trim(),
      'category': category.trim(),
      'address': address.trim(),
      'latitude': latitude,
      'longitude': longitude,
      'phone': phone.trim(),
      'openHours': openHours.trim(),
      'priceRange': priceRange.trim(),
      'description': description.trim(),
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (imageBytes != null) {
      updates['imageBase64'] = encodeBusinessImage(imageBytes);
    }
    await _firestore.collection('places').doc(placeId).update(updates);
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
      'userName': userName.trim().isEmpty
          ? 'Pelanggan Balikpapan'
          : userName.trim(),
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

  Future<void> seedInitialBalikpapanData(String systemOwnerId) async {
    final userRef = _firestore.collection('users').doc(systemOwnerId);
    final user = await userRef.get();
    final userData = user.data();
    if (userData?['adminCode']?.toString().toLowerCase() != 'sound1' ||
        userData?['sampleBusinessesSeeded'] == true) {
      return;
    }

    const examples = [
      {
        'key': 'kuliner',
        'name': 'Contoh Warung Makan Nusantara',
        'category': 'Kuliner',
        'address': 'Balikpapan Kota (alamat contoh)',
        'latitude': -1.2653,
        'longitude': 116.8312,
        'priceRange': 'Rp 15.000 - Rp 50.000',
        'description': 'Contoh usaha kuliner untuk demonstrasi aplikasi.',
      },
      {
        'key': 'kafe',
        'name': 'Contoh Kafe Senja',
        'category': 'Kafe',
        'address': 'Balikpapan Selatan (alamat contoh)',
        'latitude': -1.2685,
        'longitude': 116.8275,
        'priceRange': 'Rp 20.000 - Rp 75.000',
        'description': 'Contoh kafe. Silakan ubah informasi sesuai usaha.',
      },
      {
        'key': 'kecantikan',
        'name': 'Contoh Salon Cantik',
        'category': 'Kecantikan',
        'address': 'Balikpapan Baru (alamat contoh)',
        'latitude': -1.2450,
        'longitude': 116.8790,
        'priceRange': 'Mulai Rp 50.000',
        'description': 'Contoh salon kecantikan untuk demonstrasi aplikasi.',
      },
      {
        'key': 'otomotif',
        'name': 'Contoh Bengkel Sinar Motor',
        'category': 'Otomotif',
        'address': 'Balikpapan Utara (alamat contoh)',
        'latitude': -1.2305,
        'longitude': 116.8600,
        'priceRange': 'Mulai Rp 35.000',
        'description': 'Contoh bengkel kendaraan. Silakan ubah informasi.',
      },
      {
        'key': 'laundry',
        'name': 'Contoh Laundry Bersih Kilat',
        'category': 'Laundry',
        'address': 'Balikpapan Tengah (alamat contoh)',
        'latitude': -1.2520,
        'longitude': 116.8350,
        'priceRange': 'Mulai Rp 8.000/kg',
        'description': 'Contoh layanan laundry untuk demonstrasi aplikasi.',
      },
      {
        'key': 'pendidikan',
        'name': 'Contoh Kursus Pintar',
        'category': 'Pendidikan',
        'address': 'Balikpapan Kota (alamat contoh)',
        'latitude': -1.2653,
        'longitude': 116.8312,
        'priceRange': 'Hubungi pemilik usaha',
        'description': 'Contoh layanan pendidikan. Silakan ubah informasi.',
      },
    ];

    final batch = _firestore.batch();
    for (final example in examples) {
      final placeRef = _firestore
          .collection('places')
          .doc('${systemOwnerId}_sample_${example['key']}');
      batch.set(placeRef, {
        'id': placeRef.id,
        'ownerId': systemOwnerId,
        'name': example['name'],
        'category': example['category'],
        'address': example['address'],
        'city': 'Balikpapan',
        'latitude': (example['latitude'] as num).toDouble(),
        'longitude': (example['longitude'] as num).toDouble(),
        'phone': 'Belum diisi',
        'openHours': '09.00 - 21.00 WITA',
        'priceRange': example['priceRange'],
        'description': example['description'],
        'imageBase64': '',
        'imageUrl': '',
        'isActive': true,
        'ratingAverage': 0.0,
        'ratingCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    batch.set(userRef, {
      'sampleBusinessesSeeded': true,
    }, SetOptions(merge: true));
    await batch.commit();
  }
}
