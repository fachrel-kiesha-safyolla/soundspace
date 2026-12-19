import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../../main.dart';
import '../../services/auth_service.dart';
import '../../services/data_service.dart';
import '../../services/location_service.dart';
import '../../utils/business_category.dart';
import '../../utils/business_image.dart';

class AdminHomeScreen extends StatefulWidget {
  final String identifier;

  const AdminHomeScreen({super.key, required this.identifier});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  final AuthService _authService = AuthService();
  final DataService _dataService = DataService();
  final LocationService _locationService = LocationService();
  final ImagePicker _imagePicker = ImagePicker();

  int _currentIndex = 0;

  // Form Controllers Pendaftaran / Edit Tempat Usaha
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _openHoursController = TextEditingController();
  final _priceRangeController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _selectedCategory = 'Studio Musik';
  File? _selectedImage;
  Uint8List? _currentImageBytes;
  String? _currentImageUrl;

  bool _isActive = true;

  bool _isSaving = false;
  String? _editingPlaceId;

  @override
  void initState() {
    super.initState();
    final user = _authService.currentUser;
    if (user != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _seedSampleBusinesses(user.uid);
      });
    }
  }

  Future<void> _seedSampleBusinesses(String ownerId) async {
    try {
      await _dataService.seedInitialBalikpapanData(ownerId);
    } on FirebaseException catch (error) {
      _showSnackBar('Gagal menyiapkan data contoh usaha: ${error.message}');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _openHoursController.dispose();
    _priceRangeController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _resetForm() {
    _editingPlaceId = null;
    _nameController.clear();
    _addressController.clear();
    _phoneController.clear();
    _openHoursController.clear();
    _priceRangeController.clear();
    _descriptionController.clear();
    _selectedCategory = 'Studio Musik';
    _selectedImage = null;
    _currentImageBytes = null;
    _currentImageUrl = null;
    _isActive = true;
  }

  Future<void> _pickBusinessImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 60,
        maxWidth: 900,
      );
      if (image != null && mounted) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } on PlatformException catch (error) {
      _showSnackBar('Gagal memilih gambar: ${error.message ?? error.code}');
    }
  }

  /// Simpan atau Perbarui Tempat Usaha di Koleksi 'places'
  Future<void> _savePlace() async {
    final user = _authService.currentUser;
    if (user == null) return;

    final name = _nameController.text.trim();
    final address = _addressController.text.trim();
    final phone = _phoneController.text.trim();
    final openHours = _openHoursController.text.trim();
    final priceRange = _priceRangeController.text.trim();
    final desc = _descriptionController.text.trim();

    if (name.isEmpty || address.isEmpty || phone.isEmpty) {
      _showSnackBar('Nama usaha, alamat, dan nomor kontak/WA wajib diisi!');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final businessPosition = await _locationService.getPositionFromAddress(
        address,
      );
      if (businessPosition == null) {
        _showSnackBar(
          'Alamat usaha tidak ditemukan. Periksa alamat dan coba lagi.',
        );
        return;
      }

      final imageBytes = _selectedImage == null
          ? null
          : await _selectedImage!.readAsBytes();
      if (imageBytes != null && imageBytes.length > maxBusinessImageBytes) {
        _showSnackBar('Gambar terlalu besar. Batas ukuran gambar 600 KB.');
        return;
      }

      if (_editingPlaceId == null) {
        // Tambah Tempat Usaha Baru
        await _dataService.addPlace(
          ownerId: user.uid,
          name: name,
          category: _selectedCategory,
          address: address,
          latitude: businessPosition.latitude,
          longitude: businessPosition.longitude,
          phone: phone,
          openHours: openHours.isEmpty ? '09.00 - 22.00 WITA' : openHours,
          priceRange: priceRange.isEmpty ? 'Hubungi Pengusaha' : priceRange,
          description: desc.isEmpty ? 'Fasilitas & peralatan lengkap' : desc,
          imageBytes: imageBytes,
          isActive: _isActive,
        );
        _showSnackBar(
          'Tempat usaha baru berhasil didaftarkan!',
          isSuccess: true,
        );
      } else {
        // Perbarui Data Tempat Usaha
        await _dataService.updatePlace(
          placeId: _editingPlaceId!,
          name: name,
          category: _selectedCategory,
          address: address,
          latitude: businessPosition.latitude,
          longitude: businessPosition.longitude,
          phone: phone,
          openHours: openHours.isEmpty ? '09.00 - 22.00 WITA' : openHours,
          priceRange: priceRange.isEmpty ? 'Hubungi Pengusaha' : priceRange,
          description: desc.isEmpty ? 'Fasilitas & peralatan lengkap' : desc,
          imageBytes: imageBytes,
          isActive: _isActive,
        );
        _showSnackBar(
          'Data tempat usaha berhasil diperbarui!',
          isSuccess: true,
        );
      }

      _resetForm();
      setState(() => _currentIndex = 2); // Pindah ke Tab "Tempat Saya"
    } catch (e) {
      _showSnackBar('Gagal menyimpan data: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Isi form untuk mode Edit Tempat Usaha
  void _startEditPlace(Map<String, dynamic> data) {
    setState(() {
      _editingPlaceId = data['id'];
      _nameController.text = data['name'] ?? '';
      final category = displayBusinessCategory(data['category']);
      _selectedCategory = businessCategories.contains(category)
          ? category
          : 'Lainnya';
      _selectedImage = null;
      _currentImageBytes = decodeBusinessImage(data['imageBase64']);
      _currentImageUrl = data['imageUrl']?.toString();
      _addressController.text = data['address'] ?? '';
      _phoneController.text = data['phone'] ?? '';
      _openHoursController.text = data['openHours'] ?? '';
      _priceRangeController.text = data['priceRange'] ?? '';
      _descriptionController.text = data['description'] ?? '';
      _isActive = data['isActive'] ?? true;
      _currentIndex = 1; // Pindah ke Tab Form Edit
    });
  }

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

  /// Dialog Balas Ulasan Pelanggan
  void _showReplyDialog(String reviewId, String currentReply, bool isDark) {
    final replyController = TextEditingController(text: currentReply);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E28) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Balas Ulasan Pelanggan',
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black87,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: TextField(
            controller: replyController,
            style: TextStyle(color: isDark ? Colors.white : Colors.black87),
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Tuliskan balasan Anda sebagai Pengusaha...',
              hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13),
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
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple.shade600,
              ),
              onPressed: () async {
                final text = replyController.text.trim();
                await _dataService.addReplyToReview(
                  reviewId: reviewId,
                  replyText: text,
                );
                if (context.mounted) {
                  Navigator.pop(context);
                  _showSnackBar(
                    'Balasan ulasan berhasil dikirim!',
                    isSuccess: true,
                  );
                }
              },
              child: const Text(
                'KIRIM BALASAN',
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
  }

  /// Dialog Edit Profil Pengusaha (BISA MENGEDIT NAMA, GMAIL, PHONE, CITY, & KODE PENGUSAHA)
  void _showEditProfileModal(
    String currentUsername,
    String currentEmail,
    String currentPhone,
    String currentCity,
    String currentCode,
    bool isDark,
  ) {
    final nameEditController = TextEditingController(text: currentUsername);
    final emailEditController = TextEditingController(text: currentEmail);
    final phoneEditController = TextEditingController(text: currentPhone);
    final cityEditController = TextEditingController(
      text: currentCity.isEmpty ? 'Balikpapan' : currentCity,
    );
    final codeEditController = TextEditingController(text: currentCode);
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
                          'Edit Profil Pengusaha',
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
                        labelText: 'Nama Pengusaha / Toko',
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
                        labelText: 'Nomor Telepon / WA Usaha',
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
                      controller: codeEditController,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Kode Pengusaha (Admin Code)',
                        hintText: 'Contoh: admin01 (minimal 6 karakter)',
                        hintStyle: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 12,
                        ),
                        prefixIcon: const Icon(
                          Icons.vpn_key_rounded,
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
                        labelText: 'Kota / Wilayah Operasional',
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
                                    adminCode: codeEditController.text,
                                  );
                                  if (context.mounted) {
                                    Navigator.pop(context);
                                    _showSnackBar(
                                      'Profil Pengusaha berhasil diperbarui!',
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

  /// Modal Pantau & Balas Ulasan untuk tempat tertentu
  void _showReviewsModal(String placeId, String placeName, bool isDark) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E1E28) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          maxChildSize: 0.95,
          minChildSize: 0.4,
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
                  Text(
                    'Pantau & Balas Ulasan: $placeName',
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Sebagai Pengusaha, Anda dapat memberikan balasan tanggapan atas ulasan pelanggan.',
                    style: TextStyle(
                      color: isDark ? Colors.grey : Colors.grey.shade600,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 16),

                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _dataService.streamReviews(placeId),
                    builder: (context, snapshot) {
                      final reviews = snapshot.data?.docs ?? [];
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
                              'Belum ada ulasan dari pelanggan untuk tempat usaha ini.',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        );
                      }

                      return Column(
                        children: reviews.map((doc) {
                          final rData = doc.data();
                          final reviewId = doc.id;
                          final rName = rData['userName'] ?? 'Pelanggan';
                          final rRating =
                              (rData['rating'] as num?)?.toDouble() ?? 5.0;
                          final rComment = rData['comment'] ?? '';
                          final reply = rData['reply'] as String? ?? '';

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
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
                                        fontSize: 14,
                                      ),
                                    ),
                                    Row(
                                      children: List.generate(
                                        5,
                                        (index) => Icon(
                                          index < rRating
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
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 10),

                                if (reply.isNotEmpty) ...[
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
                                              'Balasan Anda (Pengusaha):',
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
                                  const SizedBox(height: 8),
                                ],

                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    style: TextButton.styleFrom(
                                      foregroundColor: Colors.deepPurpleAccent,
                                    ),
                                    icon: const Icon(
                                      Icons.reply_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      reply.isEmpty
                                          ? 'Balas Ulasan'
                                          : 'Edit Balasan',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                    onPressed: () => _showReplyDialog(
                                      reviewId,
                                      reply,
                                      isDark,
                                    ),
                                  ),
                                ),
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
                Icons.storefront_rounded,
                color: Colors.deepPurpleAccent,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Pengusaha',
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
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                SizedBox(width: 4),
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
          _buildFormTab(isDark),
          _buildMyPlacesTab(user, isDark),
          _buildProfileTab(user, isDark),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          if (index != 1 && _editingPlaceId != null) {
            _resetForm();
          }
          setState(() => _currentIndex = index);
        },
        backgroundColor: isDark ? const Color(0xFF1E1E28) : Colors.white,
        selectedItemColor: Colors.deepPurpleAccent,
        unselectedItemColor: Colors.grey.shade600,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_business_rounded),
            label: 'Daftar Tempat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.store_rounded),
            label: 'Tempat Saya',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  // TAB 1: DASHBOARD OVERVIEW
  Widget _buildDashboardTab(User? user, bool isDark) {
    final ownerId = user?.uid ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Welcome Pengusaha
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.deepPurple.shade800, Colors.indigo.shade900],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.deepPurple.shade900.withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.white.withValues(alpha: 0.25),
                  child: const Icon(
                    Icons.storefront,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pengusaha SoundSpace',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      Text(
                        user?.displayName ?? widget.identifier,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'ID Usaha: ${ownerId.isNotEmpty ? ownerId.substring(0, 8) : "-"}...',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          Text(
            'Kelola Tempat Usaha',
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black87,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          _buildActionCard(
            isDark: isDark,
            title: 'Daftarkan Usaha',
            subtitle: 'Studio, toko, kuliner, jasa, dan kategori lainnya',
            icon: Icons.add_business_rounded,
            color: Colors.deepPurpleAccent,
            onTap: () {
              _resetForm();
              setState(() => _currentIndex = 1);
            },
          ),
          const SizedBox(height: 24),

          // Ringkasan Tempat Usaha Milik Saya
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tempat Usaha Milik Saya',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _currentIndex = 2),
                child: const Text(
                  'Kelola Semua',
                  style: TextStyle(color: Colors.deepPurpleAccent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _dataService.streamPlacesForOwner(ownerId),
            builder: (context, snapshot) {
              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E1E28) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Text(
                      'Anda belum memiliki tempat usaha terdaftar. Daftarkan tempat pertama Anda!',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ),
                );
              }

              return Column(
                children: docs.take(3).map((doc) {
                  final data = doc.data();
                  final category = data['category'];
                  final isActive = data['isActive'] ?? true;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E1E28) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          businessCategoryIcon(category),
                          color: Colors.deepPurpleAccent,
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
                                ),
                              ),
                              Text(
                                displayBusinessCategory(category),
                                style: const TextStyle(
                                  color: Colors.deepPurpleAccent,
                                  fontSize: 11,
                                ),
                              ),
                              Text(
                                data['address'] ?? '',
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 11,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isActive
                                ? Colors.green.withValues(alpha: 0.2)
                                : Colors.red.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isActive ? 'BUKA' : 'TUTUP',
                            style: TextStyle(
                              color: isActive ? Colors.green : Colors.redAccent,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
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
  }

  // TAB 2: FORM PENDAFTARAN / EDIT TEMPAT
  Widget _buildFormTab(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _editingPlaceId == null
                    ? 'Pendaftaran Tempat Usaha Baru'
                    : 'Edit Data Tempat Usaha',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (_editingPlaceId != null)
                TextButton(
                  onPressed: () => setState(() => _resetForm()),
                  child: const Text(
                    'Batal Edit',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Daftarkan usaha agar ditemukan pelanggan. Alamat dipakai untuk menghitung jarak.',
            style: TextStyle(
              color: isDark ? Colors.grey : Colors.grey.shade600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 20),

          // Pilih kategori yang paling sesuai dengan jenis usaha.
          const Text(
            'Kategori:',
            style: TextStyle(
              color: Colors.deepPurpleAccent,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          InputDecorator(
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.category_outlined,
                color: Colors.deepPurpleAccent,
              ),
              filled: true,
              fillColor: isDark ? const Color(0xFF1E1E28) : Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedCategory,
                isExpanded: true,
                items: businessCategories
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ),
                    )
                    .toList(),
                onChanged: (category) {
                  if (category != null) {
                    setState(() => _selectedCategory = category);
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildBusinessImagePicker(isDark),
          const SizedBox(height: 16),

          _buildFormTextField(
            _nameController,
            'Nama Tempat Usaha',
            'Contoh: SoundWave Studio Balikpapan',
            Icons.business,
            isDark,
          ),
          const SizedBox(height: 14),
          _buildFormTextField(
            _addressController,
            'Alamat Lengkap (Lokasi)',
            'Contoh: Jl. Sudirman Klandasan, Balikpapan',
            Icons.location_on,
            isDark,
          ),
          const SizedBox(height: 14),
          _buildFormTextField(
            _phoneController,
            'Nomor Kontak / WhatsApp',
            'Contoh: 081234567890',
            Icons.phone,
            isDark,
          ),
          const SizedBox(height: 14),
          _buildFormTextField(
            _openHoursController,
            'Jam Operasional',
            'Contoh: 09.00 - 23.00 WITA',
            Icons.access_time,
            isDark,
          ),
          const SizedBox(height: 14),
          _buildFormTextField(
            _priceRangeController,
            'Kisaran Harga / Tarif',
            'Contoh: Rp 75.000 / jam atau mulai Rp 50.000',
            Icons.attach_money,
            isDark,
          ),
          const SizedBox(height: 14),
          _buildFormTextField(
            _descriptionController,
            'Fasilitas & Deskripsi Tempat',
            'Contoh: AC 2PK, Soundproof, Drum Pearl, Amp Marshall',
            Icons.description,
            isDark,
          ),
          const SizedBox(height: 16),

          // Sakelar Keaktifan (BUKA / TUTUP)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E28) : Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      _isActive ? Icons.visibility : Icons.visibility_off,
                      color: _isActive ? Colors.green : Colors.redAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isActive ? 'STATUS USAHA: BUKA' : 'STATUS USAHA: TUTUP',
                      style: TextStyle(
                        color: _isActive ? Colors.green : Colors.redAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                Switch(
                  value: _isActive,
                  activeThumbColor: Colors.green,
                  onChanged: (val) => setState(() => _isActive = val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple.shade600,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _isSaving ? null : _savePlace,
              child: _isSaving
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(
                      _editingPlaceId == null
                          ? 'SIMPAN & PUBLIKASIKAN TEMPAT'
                          : 'PERBARUI DATA TEMPAT',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBusinessImagePicker(bool isDark) {
    final imageUrl = _currentImageUrl?.trim() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Foto Usaha:',
          style: TextStyle(
            color: Colors.deepPurpleAccent,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: double.infinity,
            height: 180,
            child: _selectedImage != null
                ? Image.file(_selectedImage!, fit: BoxFit.cover)
                : _currentImageBytes != null
                ? Image.memory(_currentImageBytes!, fit: BoxFit.cover)
                : imageUrl.isNotEmpty
                ? Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        _buildImagePlaceholder(isDark),
                  )
                : _buildImagePlaceholder(isDark),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _isSaving ? null : _pickBusinessImage,
          icon: const Icon(Icons.photo_library_outlined),
          label: Text(
            _selectedImage != null ||
                    _currentImageBytes != null ||
                    imageUrl.isNotEmpty
                ? 'Ganti Gambar'
                : 'Pilih Gambar',
          ),
        ),
      ],
    );
  }

  Widget _buildImagePlaceholder(bool isDark) {
    return Container(
      color: isDark ? const Color(0xFF2A2A38) : const Color(0xFFEFEFF5),
      child: const Center(
        child: Icon(
          Icons.add_photo_alternate_outlined,
          size: 44,
          color: Colors.grey,
        ),
      ),
    );
  }

  // TAB 3: DAFTAR TEMPAT MILIK SAYA
  Widget _buildMyPlacesTab(User? user, bool isDark) {
    final ownerId = user?.uid ?? '';

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF121218)
          : const Color(0xFFF4F5FA),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.deepPurple.shade600,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Tambah Tempat Usaha',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        onPressed: () {
          _resetForm();
          setState(() => _currentIndex = 1);
        },
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _dataService.streamPlacesForOwner(ownerId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.deepPurpleAccent),
            );
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.storefront_outlined,
                    size: 64,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Anda belum mendaftarkan tempat usaha.',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple.shade600,
                    ),
                    onPressed: () {
                      _resetForm();
                      setState(() => _currentIndex = 1);
                    },
                    child: const Text(
                      'Daftarkan Tempat Pertama',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data();
              final id = data['id'] ?? docs[index].id;
              final name = data['name'] ?? 'Tempat Usaha';
              final category = data['category'] ?? 'studio';
              final address = data['address'] ?? 'Balikpapan';
              final priceRange = data['priceRange'] ?? '-';
              final phone = data['phone'] ?? '-';
              final isActive = data['isActive'] ?? true;
              final ratingAvg =
                  (data['ratingAverage'] as num?)?.toDouble() ?? 0.0;
              final ratingCount = (data['ratingCount'] as num?)?.toInt() ?? 0;

              return Card(
                color: isDark ? const Color(0xFF1E1E28) : Colors.white,
                margin: const EdgeInsets.only(bottom: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Tempat & Sakelar Status Buka/Tutup
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.deepPurple.shade800
                                .withValues(alpha: 0.25),
                            radius: 22,
                            child: Icon(
                              businessCategoryIcon(category),
                              color: Colors.deepPurpleAccent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.white
                                        : Colors.black87,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  'Kategori: ${displayBusinessCategory(category)}',
                                  style: const TextStyle(
                                    color: Colors.deepPurpleAccent,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            children: [
                              Text(
                                isActive ? 'BUKA' : 'TUTUP',
                                style: TextStyle(
                                  color: isActive
                                      ? Colors.green
                                      : Colors.redAccent,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Switch(
                                value: isActive,
                                activeThumbColor: Colors.green,
                                onChanged: (val) =>
                                    _dataService.togglePlaceActive(id, val),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Alamat / Lokasi: $address',
                        style: TextStyle(
                          color: isDark ? Colors.grey : Colors.grey.shade700,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        'Harga: $priceRange',
                        style: TextStyle(
                          color: isDark
                              ? Colors.greenAccent
                              : Colors.green.shade700,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        'Kontak / WA: $phone',
                        style: TextStyle(
                          color: isDark
                              ? Colors.grey.shade300
                              : Colors.grey.shade800,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Baris Rating & Tombol Aksi
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Icon(
                                  ratingCount > 0
                                      ? Icons.star_rounded
                                      : Icons.star_border_rounded,
                                  color: ratingCount > 0
                                      ? Colors.amber
                                      : Colors.grey,
                                  size: 18,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    ratingCount > 0
                                        ? '$ratingAvg ($ratingCount ulasan)'
                                        : 'Belum ada ulasan',
                                    style: TextStyle(
                                      color: ratingCount > 0
                                          ? (isDark
                                                ? Colors.white
                                                : Colors.black87)
                                          : Colors.grey,
                                      fontSize: 12,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.deepPurpleAccent,
                                  side: const BorderSide(
                                    color: Colors.deepPurpleAccent,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                icon: const Icon(Icons.rate_review, size: 13),
                                label: const Text(
                                  'Pantau Ulasan',
                                  style: TextStyle(fontSize: 11),
                                ),
                                onPressed: () =>
                                    _showReviewsModal(id, name, isDark),
                              ),
                              const SizedBox(width: 4),
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  color: Colors.deepPurpleAccent,
                                  size: 22,
                                ),
                                tooltip: 'Edit Tempat Usaha',
                                onPressed: () => _startEditPlace(data),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                  size: 22,
                                ),
                                tooltip: 'Hapus Tempat Usaha',
                                onPressed: () => _dataService.deletePlace(id),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  // TAB 4: PROFIL PENGUSAHA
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
        final adminCode =
            data['adminCode'] as String? ??
            (data['loginType'] == 'code' ? identifier : '-');

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 20),
              CircleAvatar(
                radius: 46,
                backgroundColor: Colors.deepPurple.shade700,
                child: const Icon(
                  Icons.storefront,
                  size: 50,
                  color: Colors.white,
                ),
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

              // Tombol EDIT PROFIL PENGUSAHA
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
                  'EDIT PROFIL PENGUSAHA',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                onPressed: () => _showEditProfileModal(
                  name,
                  email,
                  phone,
                  city,
                  adminCode,
                  isDark,
                ),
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
                        Icons.vpn_key_rounded,
                        color: Colors.deepPurpleAccent,
                      ),
                      title: Text(
                        'Kode Pengusaha (Admin Code)',
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      subtitle: Text(
                        adminCode.isEmpty ? '-' : adminCode,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const Divider(color: Colors.grey, height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.storefront,
                        color: Colors.deepPurpleAccent,
                      ),
                      title: Text(
                        'ID Usaha Pengusaha',
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      subtitle: Text(
                        user?.uid ?? '-',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const Divider(color: Colors.grey, height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.location_city,
                        color: Colors.deepPurpleAccent,
                      ),
                      title: Text(
                        'Wilayah Operasional Usaha',
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      subtitle: Text(
                        '$city, Kalimantan Timur',
                        style: const TextStyle(color: Colors.grey),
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
                    'KELUAR AKUN PENGUSAHA',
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
                          'Apakah Anda yakin ingin keluar dari akun Pengusaha?',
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

  Widget _buildFormTextField(
    TextEditingController controller,
    String label,
    String hint,
    IconData icon,
    bool isDark,
  ) {
    return TextField(
      controller: controller,
      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13),
        labelStyle: TextStyle(
          color: isDark ? Colors.grey.shade400 : Colors.grey.shade700,
          fontSize: 14,
        ),
        prefixIcon: Icon(icon, color: Colors.deepPurpleAccent),
        filled: true,
        fillColor: isDark ? const Color(0xFF1E1E28) : const Color(0xFFF2F2F7),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildActionCard({
    required bool isDark,
    required String title,
    required String subtitle,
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 36, color: color),
              const SizedBox(height: 10),
              Text(
                title,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
