import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'screens/splash/splash_screen.dart';
import 'screens/home/admin_home_screen.dart';
import 'screens/home/user_home_screen.dart';

/// ValueNotifier untuk mengontrol mode terang (Light Mode) dan gelap (Dark Mode) secara global
final ValueNotifier<ThemeMode> themeModeNotifier =
    ValueNotifier<ThemeMode>(ThemeMode.dark);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const SoundSpaceApp());
}

class SoundSpaceApp extends StatelessWidget {
  const SoundSpaceApp({super.key});

  /// Fungsi global untuk beralih mode terang/gelap
  static void toggleTheme() {
    themeModeNotifier.value = themeModeNotifier.value == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, currentThemeMode, child) {
        return MaterialApp(
          title: 'SoundSpace',
          debugShowCheckedModeBanner: false,
          themeMode: currentThemeMode,
          // Tema Terang (Light Mode)
          theme: ThemeData(
            brightness: Brightness.light,
            scaffoldBackgroundColor: const Color(0xFFF4F5FA),
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.deepPurple,
              brightness: Brightness.light,
            ),
            useMaterial3: true,
          ),
          // Tema Gelap (Dark Mode)
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF121218),
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.deepPurple,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
          home: const AuthGate(),
        );
      },
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: isDark ? const Color(0xFF121218) : const Color(0xFFF4F5FA),
            body: const Center(
              child: CircularProgressIndicator(color: Colors.deepPurpleAccent),
            ),
          );
        }

        final user = authSnapshot.data;
        if (user == null) {
          return const SplashScreen();
        }

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(),
          builder: (context, docSnapshot) {
            if (docSnapshot.connectionState == ConnectionState.waiting ||
                !docSnapshot.hasData ||
                !docSnapshot.data!.exists) {
              return Scaffold(
                backgroundColor: isDark ? const Color(0xFF121218) : const Color(0xFFF4F5FA),
                body: const Center(
                  child: CircularProgressIndicator(color: Colors.amberAccent),
                ),
              );
            }

            final data = docSnapshot.data!.data()!;
            final role = data['role'] as String? ?? 'user';
            final identifier = data['identifier'] as String? ?? '';

            if (role == 'admin') {
              return AdminHomeScreen(identifier: identifier);
            }
            return UserHomeScreen(identifier: identifier);
          },
        );
      },
    );
  }
}
