import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Mengubah input email atau nomor HP menjadi format email untuk Firebase Auth
  ({String authEmail, String identifier, String type}) _parseIdentifier(
    String rawInput,
  ) {
    final input = rawInput.trim();
    if (input.isEmpty) {
      throw AuthException('Email atau nomor HP wajib diisi.');
    }

    if (input.contains('@')) {
      final email = input.toLowerCase();
      if (!email.contains('.')) {
        throw AuthException('Format email tidak valid.');
      }
      return (authEmail: email, identifier: email, type: 'email');
    }

    final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 9) {
      throw AuthException(
        'Masukkan email yang valid atau nomor HP minimal 9 digit.',
      );
    }

    return (
      authEmail: '$digits@phone.soundspace.app',
      identifier: digits,
      type: 'phone',
    );
  }

  /// Mengubah kode admin menjadi kredensial internal Firebase Auth
  ({String authEmail, String internalPassword, String cleanCode})
      _parseAdminCode(String rawCode) {
    final cleanCode = rawCode.trim().toLowerCase().replaceAll(
          RegExp(r'\s+'),
          '',
        );
    if (cleanCode.length < 6) {
      throw AuthException('Kode pengusaha minimal 6 karakter.');
    }
    if (!RegExp(r'^[a-z0-9_-]+$').hasMatch(cleanCode)) {
      throw AuthException(
        'Kode pengusaha hanya boleh huruf, angka, garis bawah (_), atau strip (-).',
      );
    }

    return (
      authEmail: 'admin_$cleanCode@code.soundspace.app',
      internalPassword: 'SS_AdminCode#$cleanCode',
      cleanCode: cleanCode,
    );
  }

  /// Stream data profil pengguna dari Firestore
  Stream<DocumentSnapshot<Map<String, dynamic>>> streamUserData(String uid) {
    return _firestore.collection('users').doc(uid).snapshots();
  }

  /// Memulihkan atau membuat dokumen pengguna di Firestore jika terhapus
  Future<void> _restoreOrCreateUserDoc({
    required String uid,
    required String username,
    required String role,
    required String type,
    required String identifier,
    required String authEmail,
    String adminCode = '',
  }) async {
    await _firestore.collection('users').doc(uid).set({
      'uid': uid,
      'username': username,
      'name': username,
      'role': role,
      'city': 'Balikpapan',
      'loginType': type,
      'identifier': identifier,
      'authEmail': authEmail,
      'adminCode': adminCode,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Daftar Pengguna atau Admin memakai Email/Nomor + Password + Nama Pengguna (PENCEGAHAN DUPLIKAT)
  Future<void> registerWithEmailOrPhone({
    required String username,
    required String identifier,
    required String password,
    required String role, // 'user' atau 'admin'
  }) async {
    final cleanUsername = username.trim();
    if (cleanUsername.isEmpty) {
      throw AuthException('Nama pengguna (username) wajib diisi.');
    }

    final parsed = _parseIdentifier(identifier);
    if (password.length < 6) {
      throw AuthException('Password minimal 6 karakter.');
    }

    // 1. Cek apakah Email/Gmail atau nomor sudah terdaftar di Firestore
    final existingEmailQuery = await _firestore
        .collection('users')
        .where('authEmail', isEqualTo: parsed.authEmail)
        .get();
    if (existingEmailQuery.docs.isNotEmpty) {
      throw AuthException('Email / Gmail atau nomor ini sudah terdaftar. Silakan gunakan akun lain atau masuk.');
    }

    // 2. Cek apakah Username sudah digunakan oleh pengguna lain
    final existingUsernameQuery = await _firestore
        .collection('users')
        .where('username', isEqualTo: cleanUsername)
        .get();
    if (existingUsernameQuery.docs.isNotEmpty) {
      throw AuthException('Nama pengguna (username) "$cleanUsername" sudah digunakan. Silakan pilih nama lain.');
    }

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: parsed.authEmail,
        password: password,
      );

      await credential.user?.updateDisplayName(cleanUsername);

      await _restoreOrCreateUserDoc(
        uid: credential.user!.uid,
        username: cleanUsername,
        role: role,
        type: parsed.type,
        identifier: parsed.identifier,
        authEmail: parsed.authEmail,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw AuthException('Email / Gmail atau nomor ini sudah terdaftar di sistem. Silakan masuk (login).');
      }
      throw AuthException(_mapFirebaseError(e));
    }
  }

  /// Login Pengguna atau Admin memakai Email/Nomor + Password
  Future<void> loginWithEmailOrPhone({
    required String identifier,
    required String password,
    required String expectedRole, // 'user' atau 'admin'
  }) async {
    final parsed = _parseIdentifier(identifier);
    if (password.isEmpty) {
      throw AuthException('Password wajib diisi.');
    }

    await _verifyRoleBeforeLogin(parsed.authEmail, expectedRole);

    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: parsed.authEmail,
        password: password,
      );

      if (cred.user != null) {
        final doc = await _firestore.collection('users').doc(cred.user!.uid).get();
        if (!doc.exists) {
          await _restoreOrCreateUserDoc(
            uid: cred.user!.uid,
            username: cred.user!.displayName ?? parsed.identifier,
            role: expectedRole,
            type: parsed.type,
            identifier: parsed.identifier,
            authEmail: parsed.authEmail,
          );
        }
      }
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseError(e));
    }
  }

  /// Daftar Admin memakai Kode + Nama Pengguna (PENCEGAHAN DUPLIKAT KODE & USERNAME)
  Future<void> registerAdminWithCode({
    required String username,
    required String code,
  }) async {
    final cleanUsername = username.trim();
    if (cleanUsername.isEmpty) {
      throw AuthException('Nama pengguna (username) pengusaha wajib diisi.');
    }

    final parsed = _parseAdminCode(code);

    // 1. Cek apakah Kode Pengusaha sudah terdaftar
    final existingCodeQuery = await _firestore
        .collection('users')
        .where('adminCode', isEqualTo: parsed.cleanCode)
        .get();
    if (existingCodeQuery.docs.isNotEmpty) {
      throw AuthException('Kode Pengusaha "${parsed.cleanCode}" sudah digunakan. Silakan pilih kode lain.');
    }

    // 2. Cek apakah Username sudah digunakan
    final existingUsernameQuery = await _firestore
        .collection('users')
        .where('username', isEqualTo: cleanUsername)
        .get();
    if (existingUsernameQuery.docs.isNotEmpty) {
      throw AuthException('Nama pengguna (username) "$cleanUsername" sudah digunakan. Silakan pilih nama lain.');
    }

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: parsed.authEmail,
        password: parsed.internalPassword,
      );

      await credential.user?.updateDisplayName(cleanUsername);

      await _restoreOrCreateUserDoc(
        uid: credential.user!.uid,
        username: cleanUsername,
        role: 'admin',
        type: 'code',
        identifier: parsed.cleanCode,
        authEmail: parsed.authEmail,
        adminCode: parsed.cleanCode,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw AuthException('Kode Pengusaha ini sudah terdaftar. Silakan gunakan kode lain atau masuk.');
      }
      throw AuthException(_mapFirebaseError(e));
    }
  }

  /// Login Admin memakai Kode
  Future<void> loginAdminWithCode({required String code}) async {
    final parsed = _parseAdminCode(code);

    await _verifyRoleBeforeLogin(parsed.authEmail, 'admin');

    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: parsed.authEmail,
        password: parsed.internalPassword,
      );

      if (cred.user != null) {
        final doc = await _firestore.collection('users').doc(cred.user!.uid).get();
        if (!doc.exists) {
          await _restoreOrCreateUserDoc(
            uid: cred.user!.uid,
            username: cred.user!.displayName ?? 'Pengusaha ${parsed.cleanCode}',
            role: 'admin',
            type: 'code',
            identifier: parsed.cleanCode,
            authEmail: parsed.authEmail,
            adminCode: parsed.cleanCode,
          );
        }
      }
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseError(e));
    }
  }

  /// Perbarui Profil / Validasi Duplikat Email & Kode Pengusaha
  Future<void> updateUserProfile({
    required String uid,
    required String username,
    String? email,
    String? phoneNumber,
    String? city,
    String? adminCode,
  }) async {
    final cleanUsername = username.trim();
    if (cleanUsername.isEmpty) {
      throw AuthException('Nama pengguna tidak boleh kosong.');
    }

    // Cek duplikat username dengan user lain
    final usernameCheck = await _firestore
        .collection('users')
        .where('username', isEqualTo: cleanUsername)
        .get();
    for (var doc in usernameCheck.docs) {
      if (doc.id != uid) {
        throw AuthException('Nama pengguna (username) "$cleanUsername" sudah digunakan oleh akun lain.');
      }
    }

    final user = _auth.currentUser;
    final cleanEmail = email?.trim().toLowerCase();

    if (cleanEmail != null && cleanEmail.isNotEmpty) {
      final emailCheck = await _firestore
          .collection('users')
          .where('authEmail', isEqualTo: cleanEmail)
          .get();
      for (var doc in emailCheck.docs) {
        if (doc.id != uid) {
          throw AuthException('Email / Gmail ini sudah digunakan oleh akun lain.');
        }
      }
    }

    if (adminCode != null && adminCode.trim().isNotEmpty) {
      final cleanCode = adminCode.trim().toLowerCase();
      final codeCheck = await _firestore
          .collection('users')
          .where('adminCode', isEqualTo: cleanCode)
          .get();
      for (var doc in codeCheck.docs) {
        if (doc.id != uid) {
          throw AuthException('Kode Pengusaha "$cleanCode" sudah digunakan oleh akun lain.');
        }
      }
    }

    if (user != null && user.uid == uid) {
      await user.updateDisplayName(cleanUsername);

      if (cleanEmail != null && cleanEmail.isNotEmpty && cleanEmail != user.email) {
        try {
          await user.verifyBeforeUpdateEmail(cleanEmail);
        } catch (e) {
          debugPrint('Info updateEmail Firebase Auth: $e');
        }
      }
    }

    final Map<String, dynamic> updateData = {
      'username': cleanUsername,
      'name': cleanUsername,
      if (cleanEmail != null && cleanEmail.isNotEmpty) ...{
        'email': cleanEmail,
        'identifier': cleanEmail,
        'authEmail': cleanEmail,
      },
      if (phoneNumber != null) 'phoneNumber': phoneNumber.trim(),
      if (city != null) 'city': city.trim(),
      if (adminCode != null && adminCode.trim().isNotEmpty) ...{
        'adminCode': adminCode.trim().toLowerCase(),
        'identifier': adminCode.trim().toLowerCase(),
        'authEmail': 'admin_${adminCode.trim().toLowerCase()}@code.soundspace.app',
      },
      'updatedAt': FieldValue.serverTimestamp(),
    };

    await _firestore.collection('users').doc(uid).update(updateData);
  }

  /// Cek apakah role akun di Firestore cocok dengan tab yang dipilih
  Future<void> _verifyRoleBeforeLogin(
    String authEmail,
    String expectedRole,
  ) async {
    final query = await _firestore
        .collection('users')
        .where('authEmail', isEqualTo: authEmail)
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      final savedRole = query.docs.first.data()['role'] as String?;
      if (savedRole != null && savedRole != expectedRole) {
        final targetLabel = savedRole == 'admin' ? 'Pengusaha' : 'Pelanggan';
        throw AuthException(
          'Akun ini terdaftar sebagai $targetLabel. Silakan masuk melalui tab $targetLabel.',
        );
      }
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  String _mapFirebaseError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'Akun (email/nomor/kode) ini sudah terdaftar. Silakan masuk (login).';
      case 'invalid-credential':
      case 'user-not-found':
      case 'wrong-password':
        return 'Email/nomor/kode atau password salah.';
      case 'weak-password':
        return 'Password terlalu lemah (minimal 6 karakter).';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Coba lagi.';
      default:
        return e.message ?? 'Terjadi kesalahan autentikasi.';
    }
  }
}
