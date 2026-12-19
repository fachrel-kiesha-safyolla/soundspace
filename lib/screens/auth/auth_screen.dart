import 'package:flutter/material.dart';

import '../../main.dart';
import '../../services/auth_service.dart';

class AuthScreen extends StatefulWidget {
  final String? initialRole;

  const AuthScreen({super.key, this.initialRole});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _authService = AuthService();
  final _usernameController = TextEditingController();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _codeController = TextEditingController();

  late String _selectedRole; // 'user' atau 'admin'
  bool _isLogin = true;
  bool _useAdminCode = false;
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.initialRole ?? 'user';
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _identifierController.dispose();
    _passwordController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      if (_selectedRole == 'admin' && _useAdminCode) {
        if (_isLogin) {
          await _authService.loginAdminWithCode(code: _codeController.text);
        } else {
          await _authService.registerAdminWithCode(
            username: _usernameController.text,
            code: _codeController.text,
          );
        }
      } else {
        if (_isLogin) {
          await _authService.loginWithEmailOrPhone(
            identifier: _identifierController.text,
            password: _passwordController.text,
            expectedRole: _selectedRole,
          );
        } else {
          await _authService.registerWithEmailOrPhone(
            username: _usernameController.text,
            identifier: _identifierController.text,
            password: _passwordController.text,
            role: _selectedRole,
          );
        }
      }

      // Berhasil Login / Daftar -> Pop AuthScreen kembali ke AuthGate utama
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPengusaha = _selectedRole == 'admin';
    final isCodeMode = isPengusaha && _useAdminCode;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF121218)
          : const Color(0xFFF4F5FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: isDark ? Colors.white : Colors.black87,
          ),
          onPressed: () => Navigator.maybePop(context),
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
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Logo & Brand
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        Colors.deepPurple.shade600,
                        Colors.indigo.shade800,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.deepPurple.withValues(alpha: 0.4),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.graphic_eq_rounded,
                    size: 48,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'SoundSpace',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : Colors.black87,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.deepPurple.shade900.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.deepPurpleAccent,
                        width: 1,
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 14,
                          color: Colors.deepPurpleAccent,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Khusus Wilayah Balikpapan',
                          style: TextStyle(
                            color: Colors.deepPurpleAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _isLogin
                      ? 'Masuk sebagai ${isPengusaha ? "Pengusaha" : "Pelanggan"}'
                      : 'Daftar Akun ${isPengusaha ? "Pengusaha" : "Pelanggan"}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 20),

                // Card Form Auth
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E1E28) : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isDark
                          ? Colors.grey.shade800
                          : Colors.grey.shade300,
                    ),
                    boxShadow: [
                      if (!isDark)
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Header Jenis Akun Terpilih (KINI UNGU UNIFIED)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.deepPurple.shade900.withValues(
                            alpha: 0.2,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.deepPurpleAccent),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              isPengusaha ? Icons.storefront : Icons.person,
                              color: Colors.deepPurpleAccent,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isPengusaha ? 'AKUN PENGUSAHA' : 'AKUN PELANGGAN',
                              style: const TextStyle(
                                color: Colors.deepPurpleAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Khusus Pengusaha: Email / Nomor vs Kode Admin
                      if (isPengusaha) ...[
                        SegmentedButton<bool>(
                          style: ButtonStyle(
                            backgroundColor: WidgetStateProperty.resolveWith(
                              (states) => states.contains(WidgetState.selected)
                                  ? Colors.deepPurple.shade700
                                  : (isDark
                                        ? const Color(0xFF2A2A38)
                                        : const Color(0xFFEFEFF5)),
                            ),
                            foregroundColor: WidgetStateProperty.all(
                              isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          segments: const [
                            ButtonSegment(
                              value: false,
                              label: Text('Email / Nomor'),
                            ),
                            ButtonSegment(
                              value: true,
                              label: Text('Kode Pengusaha'),
                            ),
                          ],
                          selected: {_useAdminCode},
                          onSelectionChanged: (selection) {
                            setState(() => _useAdminCode = selection.first);
                          },
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Field Nama Pengguna / Nama Pengusaha (jika Daftar)
                      if (!_isLogin) ...[
                        TextField(
                          controller: _usernameController,
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: isPengusaha
                                ? 'Nama Pengusaha / Toko'
                                : 'Nama Pengguna (Username)',
                            hintText: isPengusaha
                                ? 'Contoh: Pemilik usaha di Balikpapan'
                                : 'Contoh: andi_balikpapan',
                            hintStyle: TextStyle(color: Colors.grey.shade500),
                            labelStyle: TextStyle(
                              color: isDark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade700,
                            ),
                            prefixIcon: const Icon(
                              Icons.badge_outlined,
                              color: Colors.deepPurpleAccent,
                            ),
                            filled: true,
                            fillColor: isDark
                                ? const Color(0xFF2A2A38)
                                : const Color(0xFFF2F2F7),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Field Kode Admin (jika mode Kode)
                      if (isCodeMode)
                        TextField(
                          controller: _codeController,
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _isLoading ? null : _submit(),
                          decoration: InputDecoration(
                            labelText: 'Kode Pengusaha / Admin',
                            hintText: 'Contoh: admin01 (minimal 6 karakter)',
                            hintStyle: TextStyle(color: Colors.grey.shade500),
                            labelStyle: TextStyle(
                              color: isDark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade700,
                            ),
                            prefixIcon: const Icon(
                              Icons.vpn_key_outlined,
                              color: Colors.deepPurpleAccent,
                            ),
                            filled: true,
                            fillColor: isDark
                                ? const Color(0xFF2A2A38)
                                : const Color(0xFFF2F2F7),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        )
                      else ...[
                        // Field Email / Nomor HP
                        TextField(
                          controller: _identifierController,
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'Email atau Nomor HP',
                            hintText: 'contoh@gmail.com atau 08123456789',
                            hintStyle: TextStyle(color: Colors.grey.shade500),
                            labelStyle: TextStyle(
                              color: isDark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade700,
                            ),
                            prefixIcon: const Icon(
                              Icons.alternate_email_rounded,
                              color: Colors.deepPurpleAccent,
                            ),
                            filled: true,
                            fillColor: isDark
                                ? const Color(0xFF2A2A38)
                                : const Color(0xFFF2F2F7),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Field Password
                        TextField(
                          controller: _passwordController,
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _isLoading ? null : _submit(),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            labelStyle: TextStyle(
                              color: isDark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade700,
                            ),
                            prefixIcon: const Icon(
                              Icons.lock_outline,
                              color: Colors.deepPurpleAccent,
                            ),
                            filled: true,
                            fillColor: isDark
                                ? const Color(0xFF2A2A38)
                                : const Color(0xFFF2F2F7),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color: Colors.grey,
                              ),
                              onPressed: () {
                                setState(
                                  () => _obscurePassword = !_obscurePassword,
                                );
                              },
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),

                      // Tombol Submit Utama (UNIFIED PURPLE)
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepPurple.shade600,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 4,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _isLogin ? 'MASUK' : 'DAFTAR SEKARANG',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Toggle Mode Masuk <-> Daftar
                TextButton(
                  onPressed: _isLoading
                      ? null
                      : () => setState(() => _isLogin = !_isLogin),
                  child: Text(
                    _isLogin
                        ? 'Belum punya akun? Daftar di sini'
                        : 'Sudah punya akun? Masuk di sini',
                    style: TextStyle(
                      color: isDark
                          ? Colors.deepPurple.shade300
                          : Colors.deepPurple.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
