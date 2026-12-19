import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../main.dart';
import '../../services/auth_service.dart';
import '../../services/data_service.dart';
import '../../services/location_service.dart';
import '../../utils/business_category.dart';
import '../../utils/business_image.dart';

class UserHomeScreen extends StatefulWidget {
  final String identifier;

  const UserHomeScreen({super.key, required this.identifier});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  final AuthService _authService = AuthService();
  final DataService _dataService = DataService();
  final LocationService _locationService = LocationService();

  int _currentIndex = 0;
  String _searchQuery = '';
  String _selectedCategoryFilter = 'all';
  Position? _userPosition;
  bool _isGettingLocation = false;

  void _showSnackBar(String text, {bool isSuccess = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isSuccess
            ? Colors.green.shade700
            : Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _toggleNearbySort() async {
    if (_userPosition != null) {
      setState(() => _userPosition = null);
      return;
    }

    setState(() => _isGettingLocation = true);
    try {
      final position = await _locationService.getCurrentPosition();
      if (!mounted) return;
      setState(() => _userPosition = position);
      _showSnackBar(
        'Lokasi aktif. Usaha diurutkan dari yang terdekat.',
        isSuccess: true,
      );
    } on LocationAccessException catch (error) {
      _showSnackBar(error.message);
    } catch (error) {
      _showSnackBar('Gagal mendapatkan lokasi HP: $error');
    } finally {
      if (mounted) setState(() => _isGettingLocation = false);
    }
  }

  double? _distanceToPlace(Map<String, dynamic> data) {
    final latitude = data['latitude'];
    final longitude = data['longitude'];
    final userPosition = _userPosition;
    if (userPosition == null || latitude is! num || longitude is! num) {
      return null;
    }
    return _locationService.calculateDistanceInKm(
      userLat: userPosition.latitude,
      userLng: userPosition.longitude,
      targetLat: latitude.toDouble(),
      targetLng: longitude.toDouble(),
    );
  }

  /// Dialog Edit Profil Pelanggan
  void _showEditProfileModal(
    String currentUsername,
    String currentEmail,
    String currentPhone,
    String currentCity,
    bool isDark,
  ) {
    final nameEditController = TextEditingController(text: currentUsername);
    final emailEditController = TextEditingController(text: currentEmail);
    final phoneEditController = TextEditingController(text: currentPhone);
    final cityEditController = TextEditingController(
      text: currentCity.isEmpty ? 'Balikpapan' : currentCity,
    );
    bool isUpdating = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E1E28) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                top: 20,
                left: 20,
                right: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Edit Profil Pelanggan',
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.grey),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameEditController,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Nama Pengguna (Username)',
                        prefixIcon: const Icon(
                          Icons.person,
                          color: Colors.deepPurpleAccent,
                        ),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF2A2A38)
                            : const Color(0xFFF2F2F7),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: emailEditController,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: 'Email / Gmail',
                        hintText: 'contoh@gmail.com',
                        hintStyle: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 13,
                        ),
                        prefixIcon: const Icon(
                          Icons.email,
                          color: Colors.deepPurpleAccent,
                        ),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF2A2A38)
                            : const Color(0xFFF2F2F7),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: phoneEditController,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Nomor Telepon / WA',
                        prefixIcon: const Icon(
                          Icons.phone,
                          color: Colors.deepPurpleAccent,
                        ),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF2A2A38)
                            : const Color(0xFFF2F2F7),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: cityEditController,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Kota / Wilayah Tempat Tinggal',
                        prefixIcon: const Icon(
                          Icons.location_city,
                          color: Colors.deepPurpleAccent,
                        ),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF2A2A38)
                            : const Color(0xFFF2F2F7),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple.shade600,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: isUpdating
                            ? null
                            : () async {
                                final user = _authService.currentUser;
                                if (user == null) return;

                                setModalState(() => isUpdating = true);
                                try {
                                  await _authService.updateUserProfile(
                                    uid: user.uid,
                                    username: nameEditController.text,
                                    email: emailEditController.text,
                                    phoneNumber: phoneEditController.text,
                                    city: cityEditController.text,
                                  );
                                  if (context.mounted) {
                                    Navigator.pop(context);
                                    _showSnackBar(
                                      'Profil Pelanggan berhasil diperbarui!',
                                      isSuccess: true,
                                    );
                                  }
                                } catch (e) {
                                  _showSnackBar('Gagal memperbarui profil: $e');
                                } finally {
                                  setModalState(() => isUpdating = false);
                                }
                              },
                        child: isUpdating
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text(
                                'SIMPAN PERUBAHAN',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // Dialog untuk memberikan Penilaian & Ulasan
  void _showAddReviewDialog(String placeId, String placeName, bool isDark) {
    double selectedRating = 5.0;
    final commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E1E28) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              title: Text(
                'Beri Ulasan: $placeName',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Pilih Penilaian Bintang:',
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (index) {
                          final starValue = index + 1;
                          return IconButton(
                            padding: const EdgeInsets.all(2),
                            constraints: const BoxConstraints(),
                            icon: Icon(
                              starValue <= selectedRating
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              color: Colors.amber,
                              size: 30,
                            ),
                            onPressed: () {
                              setDialogState(() {
                                selectedRating = starValue.toDouble();
                              });
                            },
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: commentController,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black87,
                        fontSize: 13,
                      ),
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'Tuliskan ulasan atau pengalaman Anda...',
                        hintStyle: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 12,
                        ),
                        contentPadding: const EdgeInsets.all(10),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF2A2A38)
                            : const Color(0xFFF2F2F7),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple.shade600,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () async {
                    final user = _authService.currentUser;
                    if (user == null) return;

                    final userName = user.displayName ?? widget.identifier;
                    await _dataService.addReview(
                      placeId: placeId,
                      userId: user.uid,
                      userName: userName,
                      rating: selectedRating,
                      comment: commentController.text.trim(),
                    );

                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Terima kasih! Ulasan berhasil dikirim.',
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  },
                  child: const Text(
                    'KIRIM ULASAN',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Modal Detail Tempat & ULASAN
  void _showDetailModal(Map<String, dynamic> data, bool isDark) {
    final id = data['id'] ?? '';
    final name = data['name'] ?? 'Tempat Usaha';
    final category = data['category'] ?? 'studio';
    final address = data['address'] ?? 'Balikpapan';
    final phone = data['phone'] ?? '-';
    final openHours = data['openHours'] ?? '09.00 - 22.00 WITA';
    final priceRange = data['priceRange'] ?? '-';
    final description = data['description'] ?? '-';
    final imageData = (data['imageBase64'] ?? '').toString();
    final imageUrl = (data['imageUrl'] ?? '').toString();
    final ratingAvg = (data['ratingAverage'] as num?)?.toDouble() ?? 0.0;
    final ratingCount = (data['ratingCount'] as num?)?.toInt() ?? 0;
    final categoryLabel = displayBusinessCategory(category);
    final categoryIcon = businessCategoryIcon(category);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E1E28) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.82,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          expand: false,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade700,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (imageUrl.isNotEmpty) ...[
                    _buildPlaceImage(
                      imageData,
                      imageUrl: imageUrl,
                      width: double.infinity,
                      height: 190,
                      fallbackIcon: categoryIcon,
                    ),
                    const SizedBox(height: 16),
                  ],

                  // NAMA TEMPAT
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: Colors.deepPurple.shade700,
                        child: Icon(
                          categoryIcon,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Kategori: $categoryLabel',
                              style: TextStyle(
                                color: Colors.deepPurpleAccent,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // LOKASI (ALAMAT)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF2A2A38)
                          : const Color(0xFFF2F2F7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 18,
                          color: Colors.deepPurpleAccent,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Lokasi / Alamat Lengkap:',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                address,
                                style: TextStyle(
                                  color: isDark ? Colors.white : Colors.black87,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // HARGA & JAM OPERASIONAL
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF2A2A38)
                          : const Color(0xFFF2F2F7),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Harga / Tarik Sewa:',
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    priceRange,
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.greenAccent
                                          : Colors.green.shade700,
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  ratingCount > 0
                                      ? Icons.star_rounded
                                      : Icons.star_border_rounded,
                                  color: ratingCount > 0
                                      ? Colors.amber
                                      : Colors.grey,
                                  size: 22,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  ratingCount > 0 ? '$ratingAvg' : '-',
                                  style: TextStyle(
                                    color: ratingCount > 0
                                        ? (isDark
                                              ? Colors.white
                                              : Colors.black87)
                                        : Colors.grey,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  ' ($ratingCount ulasan)',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const Divider(color: Colors.grey, height: 16),
                        Row(
                          children: [
                            const Icon(
                              Icons.access_time_rounded,
                              size: 16,
                              color: Colors.deepPurpleAccent,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Jam Operasional: $openHours',
                                style: TextStyle(
                                  color: isDark ? Colors.white : Colors.black87,
                                  fontSize: 12,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // FASILITAS / DESKRIPSI
                  Text(
                    'Fasilitas & Deskripsi Tempat:',
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF2A2A38)
                          : const Color(0xFFF2F2F7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      description.isEmpty ? '-' : description,
                      style: TextStyle(
                        color: isDark
                            ? Colors.grey.shade300
                            : Colors.grey.shade800,
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // KONTAK / WHATSAPP
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF2A2A38)
                          : const Color(0xFFF2F2F7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.phone, size: 18, color: Colors.green),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Kontak / WhatsApp Pengusaha:',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              phone,
                              style: TextStyle(
                                color: isDark
                                    ? Colors.greenAccent
                                    : Colors.green.shade700,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  const Divider(color: Colors.grey),
                  const SizedBox(height: 8),

                  // Header Ulasan & Tombol Beri Ulasan
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Penilaian & Ulasan Pelanggan',
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.deepPurpleAccent,
                          side: const BorderSide(
                            color: Colors.deepPurpleAccent,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                        ),
                        icon: const Icon(Icons.rate_review, size: 14),
                        label: const Text(
                          'Beri Ulasan',
                          style: TextStyle(fontSize: 12),
                        ),
                        onPressed: () => _showAddReviewDialog(id, name, isDark),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Stream Daftar Ulasan + Balasan dari Pengusaha
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _dataService.streamReviews(id),
                    builder: (context, reviewSnapshot) {
                      final reviews = reviewSnapshot.data?.docs ?? [];
                      if (reviews.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF2A2A38)
                                : const Color(0xFFF2F2F7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Text(
                              'Belum ada ulasan. Jadilah yang pertama memberi ulasan!',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        );
                      }

                      return Column(
                        children: reviews.map((rDoc) {
                          final rData = rDoc.data();
                          final rName = rData['userName'] ?? 'Pelanggan';
                          final rRating =
                              (rData['rating'] as num?)?.toDouble() ?? 5.0;
                          final rComment = rData['comment'] ?? '';
                          final reply = rData['reply'] as String? ?? '';

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF2A2A38)
                                  : const Color(0xFFF2F2F7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      rName,
                                      style: TextStyle(
                                        color: isDark
                                            ? Colors.white
                                            : Colors.black87,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Row(
                                      children: List.generate(
                                        5,
                                        (starIdx) => Icon(
                                          starIdx < rRating
                                              ? Icons.star_rounded
                                              : Icons.star_border_rounded,
                                          color: Colors.amber,
                                          size: 14,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (rComment.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    rComment,
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.grey.shade300
                                          : Colors.grey.shade800,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],

                                // Tampilan Balasan dari Pengusaha jika ada
                                if (reply.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.deepPurple.shade900
                                          .withValues(
                                            alpha: isDark ? 0.3 : 0.15,
                                          ),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: Colors.deepPurpleAccent
                                            .withValues(alpha: 0.5),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.reply_rounded,
                                              size: 14,
                                              color: Colors.deepPurpleAccent,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Balasan dari Pengusaha:',
                                              style: TextStyle(
                                                color: Colors.deepPurpleAccent,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          reply,
                                          style: TextStyle(
                                            color: isDark
                                                ? Colors.white
                                                : Colors.black87,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF121218)
          : const Color(0xFFF4F5FA),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E1E28) : Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.deepPurple.shade600.withValues(alpha: 0.25),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.graphic_eq_rounded,
                color: Colors.deepPurpleAccent,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'SoundSpace',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 18,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              isDark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
              color: isDark ? Colors.amberAccent : Colors.deepPurple,
            ),
            tooltip: isDark ? 'Mode Terang' : 'Mode Gelap',
            onPressed: () => SoundSpaceApp.toggleTheme(),
          ),
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.deepPurple.shade900.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.deepPurpleAccent, width: 1),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.location_on,
                  size: 14,
                  color: Colors.deepPurpleAccent,
                ),
                SizedBox(width: 5),
                Text(
                  'Balikpapan',
                  style: TextStyle(
                    color: Colors.deepPurpleAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildDashboardTab(user, isDark),
          _buildPlacesTab(isDark),
          _buildProfileTab(user, isDark),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        backgroundColor: isDark ? const Color(0xFF1E1E28) : Colors.white,
        selectedItemColor: Colors.deepPurpleAccent,
        unselectedItemColor: Colors.grey.shade600,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.storefront_rounded),
            label: 'Semua Usaha',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded),
            label: 'Profil Saya',
          ),
        ],
      ),
    );
  }

  // TAB 1: DASHBOARD PELANGGAN
  Widget _buildDashboardTab(User? user, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Menyapa Pengguna
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: user != null ? _authService.streamUserData(user.uid) : null,
            builder: (context, snapshot) {
              final data = snapshot.data?.data() ?? {};
              final name =
                  data['username'] ??
                  data['name'] ??
                  user?.displayName ??
                  widget.identifier;

              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.deepPurple.shade800,
                      Colors.indigo.shade900,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.deepPurple.shade900.withValues(alpha: 0.4),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      child: const Icon(
                        Icons.person,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Halo Pelanggan, Selamat Datang!',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          const Row(
                            children: [
                              Icon(
                                Icons.location_on,
                                size: 12,
                                color: Colors.greenAccent,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Wilayah: Balikpapan, Kaltim',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),

          // Search Bar
          TextField(
            style: TextStyle(color: isDark ? Colors.white : Colors.black87),
            onChanged: (val) =>
                setState(() => _searchQuery = val.toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Cari nama usaha, kategori, atau alamat...',
              hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13),
              prefixIcon: const Icon(
                Icons.search,
                color: Colors.deepPurpleAccent,
              ),
              filled: true,
              fillColor: isDark ? const Color(0xFF1E1E28) : Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 24),

          _buildCategoryCard(
            isDark: isDark,
            title: 'Jelajahi Semua Usaha',
            icon: Icons.storefront_rounded,
            color: Colors.deepPurpleAccent,
            onTap: () => setState(() => _currentIndex = 1),
          ),
          const SizedBox(height: 24),

          Text(
            'Usaha di Balikpapan',
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black87,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _buildFeaturedPlacesSection(isDark),
        ],
      ),
    );
  }

  // Filter kategori di sisi klien agar tidak memerlukan composite index Firestore.
  Widget _buildPlacesTab(bool isDark) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _dataService.streamActivePlaces(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.deepPurpleAccent),
          );
        }
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'Gagal memuat daftar usaha.',
              style: TextStyle(color: Colors.grey),
            ),
          );
        }
        final allDocs = snapshot.data?.docs ?? [];
        final categories =
            allDocs
                .map((doc) => displayBusinessCategory(doc.data()['category']))
                .where((category) => category != 'Usaha')
                .toSet()
                .toList()
              ..sort();

        var docs = allDocs.where((doc) {
          final category = displayBusinessCategory(doc.data()['category'])
              .toLowerCase();
          return _selectedCategoryFilter == 'all' ||
              category == _selectedCategoryFilter.toLowerCase();
        }).toList();

        if (_searchQuery.isNotEmpty) {
          docs = docs.where((doc) {
            final data = doc.data();
            final name = (data['name'] ?? '').toString().toLowerCase();
            final category = displayBusinessCategory(data['category'])
                .toLowerCase();
            final address = (data['address'] ?? '').toString().toLowerCase();
            final description = (data['description'] ?? '')
                .toString()
                .toLowerCase();
            return name.contains(_searchQuery) ||
                category.contains(_searchQuery) ||
                address.contains(_searchQuery) ||
                description.contains(_searchQuery);
          }).toList();
        }
        if (_userPosition != null) {
          docs.sort((first, second) {
            final firstDistance =
                _distanceToPlace(first.data()) ?? double.infinity;
            final secondDistance =
                _distanceToPlace(second.data()) ?? double.infinity;
            return firstDistance.compareTo(secondDistance);
          });
        }

        return Column(
          children: [
            SizedBox(
              height: 58,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                children: [
                  _buildCategoryFilterChip('all', 'Semua'),
                  ...categories.map(
                    (category) => _buildCategoryFilterChip(category, category),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _userPosition == null
                          ? 'Aktifkan lokasi untuk melihat usaha terdekat.'
                          : 'Diurutkan dari lokasi HP Anda.',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isGettingLocation ? null : _toggleNearbySort,
                    icon: _isGettingLocation
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            _userPosition == null
                                ? Icons.my_location_rounded
                                : Icons.sort_rounded,
                          ),
                    label: Text(
                      _userPosition == null ? 'Terdekat' : 'Urutan biasa',
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: docs.isEmpty
                  ? Center(
                      child: Text(
                        allDocs.isEmpty
                            ? 'Belum ada usaha yang ditampilkan.'
                            : 'Usaha tidak ditemukan.',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data();
                        final name = data['name'] ?? 'Tempat Usaha';
                        final category = data['category'];
                        final imageData = (data['imageBase64'] ?? '')
                            .toString();
                        final imageUrl = (data['imageUrl'] ?? '').toString();
                        final address = data['address'] ?? 'Balikpapan';
                        final priceRange = data['priceRange'] ?? '-';
                        final rating =
                            (data['ratingAverage'] as num?)?.toDouble() ?? 0.0;
                        final ratingCount =
                            (data['ratingCount'] as num?)?.toInt() ?? 0;
                        final distance = _distanceToPlace(data);

                        return Card(
                          color: isDark
                              ? const Color(0xFF1E1E28)
                              : Colors.white,
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: InkWell(
                            onTap: () => _showDetailModal(data, isDark),
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildPlaceImage(
                                    imageData,
                                    imageUrl: imageUrl,
                                    width: 64,
                                    height: 64,
                                    fallbackIcon: businessCategoryIcon(
                                      category,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                name,
                                                style: TextStyle(
                                                  color: isDark
                                                      ? Colors.white
                                                      : Colors.black87,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Row(
                                              children: [
                                                Icon(
                                                  ratingCount > 0
                                                      ? Icons.star_rounded
                                                      : Icons
                                                            .star_border_rounded,
                                                  color: ratingCount > 0
                                                      ? Colors.amber
                                                      : Colors.grey,
                                                  size: 16,
                                                ),
                                                Text(
                                                  ratingCount > 0
                                                      ? ' $rating ($ratingCount)'
                                                      : ' -',
                                                  style: TextStyle(
                                                    color: ratingCount > 0
                                                        ? (isDark
                                                              ? Colors.white
                                                              : Colors.black87)
                                                        : Colors.grey,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          displayBusinessCategory(category),
                                          style: const TextStyle(
                                            color: Colors.deepPurpleAccent,
                                            fontSize: 12,
                                          ),
                                        ),
                                        if (_userPosition != null) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            distance == null
                                                ? 'Lokasi usaha belum tersedia'
                                                : '${distance.toStringAsFixed(1)} km dari Anda',
                                            style: const TextStyle(
                                              color: Colors.grey,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 2),
                                        Text(
                                          address,
                                          style: const TextStyle(
                                            color: Colors.grey,
                                            fontSize: 12,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          priceRange,
                                          style: TextStyle(
                                            color: isDark
                                                ? Colors.greenAccent
                                                : Colors.green.shade700,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCategoryFilterChip(String value, String label) {
    final isSelected =
        _selectedCategoryFilter.toLowerCase() == value.toLowerCase();
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => setState(() => _selectedCategoryFilter = value),
        selectedColor: Colors.deepPurple.shade700,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : Colors.deepPurpleAccent,
        ),
        side: BorderSide(
          color: isSelected
              ? Colors.deepPurple.shade700
              : Colors.deepPurpleAccent,
        ),
      ),
    );
  }

  Widget _buildPlaceImage(
    String? imageData, {
    String? imageUrl,
    required double width,
    required double height,
    required IconData fallbackIcon,
  }) {
    final bytes = decodeBusinessImage(imageData);
    final url = imageUrl?.trim() ?? '';
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: width,
        height: height,
        child: bytes != null
            ? Image.memory(
                bytes,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _buildPlaceImagePlaceholder(fallbackIcon, height),
              )
            : url.isEmpty
            ? _buildPlaceImagePlaceholder(fallbackIcon, height)
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _buildPlaceImagePlaceholder(fallbackIcon, height),
              ),
      ),
    );
  }

  Widget _buildPlaceImagePlaceholder(IconData icon, double height) {
    return Container(
      color: Colors.deepPurple.shade800,
      child: Center(
        child: Icon(icon, color: Colors.white, size: height > 100 ? 48 : 28),
      ),
    );
  }

  // TAB 4: PROFIL PELANGGAN
  Widget _buildProfileTab(User? user, bool isDark) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: user != null ? _authService.streamUserData(user.uid) : null,
      builder: (context, snapshot) {
        final data = snapshot.data?.data() ?? {};
        final name =
            data['username'] ??
            data['name'] ??
            user?.displayName ??
            widget.identifier;
        final identifier =
            data['identifier'] ?? data['email'] ?? user?.email ?? '-';
        final email = data['email'] ?? user?.email ?? identifier;
        final phone = data['phoneNumber'] ?? '-';
        final city = data['city'] ?? 'Balikpapan';

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 20),
              CircleAvatar(
                radius: 46,
                backgroundColor: Colors.deepPurple.shade700,
                child: const Icon(Icons.person, size: 50, color: Colors.white),
              ),
              const SizedBox(height: 16),
              Text(
                name,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                email,
                style: const TextStyle(color: Colors.grey, fontSize: 14),
              ),
              const SizedBox(height: 16),

              // Tombol EDIT PROFIL PELANGGAN
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.deepPurpleAccent,
                  side: const BorderSide(color: Colors.deepPurpleAccent),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                ),
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: const Text(
                  'EDIT PROFIL PELANGGAN',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                onPressed: () =>
                    _showEditProfileModal(name, email, phone, city, isDark),
              ),
              const SizedBox(height: 28),

              Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E28) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.email,
                        color: Colors.deepPurpleAccent,
                      ),
                      title: Text(
                        'Email / Gmail',
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      subtitle: Text(
                        email,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const Divider(color: Colors.grey, height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.location_on,
                        color: Colors.deepPurpleAccent,
                      ),
                      title: Text(
                        'Kota Tempat Tinggal',
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      subtitle: Text(
                        '$city, Kalimantan Timur',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ),
                    const Divider(color: Colors.grey, height: 1),
                    const ListTile(
                      leading: Icon(Icons.star_rate, color: Colors.amber),
                      title: Text(
                        'Status Pelanggan',
                        style: TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        'Aktif & Dapat Memberi Penilaian / Ulasan',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade800,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.logout, color: Colors.white),
                  label: const Text(
                    'KELUAR AKUN PELANGGAN',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        backgroundColor: isDark
                            ? const Color(0xFF1E1E28)
                            : Colors.white,
                        title: Text(
                          'Konfirmasi Keluar',
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        content: const Text(
                          'Apakah Anda yakin ingin keluar dari akun Pelanggan?',
                          style: TextStyle(color: Colors.grey),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Batal'),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.redAccent,
                            ),
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text(
                              'Keluar',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await _authService.signOut();
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoryCard({
    required bool isDark,
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E28) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, size: 36, color: color),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturedPlacesSection(bool isDark) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _dataService.streamActivePlaces(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Gagal memuat daftar usaha.',
            style: TextStyle(color: Colors.grey),
          );
        }
        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return const Text(
            'Belum ada usaha yang ditampilkan.',
            style: TextStyle(color: Colors.grey),
          );
        }

        return Column(
          children: docs.take(4).map((doc) {
            final data = doc.data();
            final category = data['category'];
            final imageData = (data['imageBase64'] ?? '').toString();
            final imageUrl = (data['imageUrl'] ?? '').toString();

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E28) : Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: InkWell(
                onTap: () => _showDetailModal(data, isDark),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _buildPlaceImage(
                        imageData,
                        imageUrl: imageUrl,
                        width: 48,
                        height: 48,
                        fallbackIcon: businessCategoryIcon(category),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data['name'] ?? '',
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              displayBusinessCategory(category),
                              style: const TextStyle(
                                color: Colors.deepPurpleAccent,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              data['address'] ?? '',
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 11,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              data['priceRange'] ?? '',
                              style: TextStyle(
                                color: isDark
                                    ? Colors.greenAccent
                                    : Colors.green.shade700,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
