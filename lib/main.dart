import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'pages/main_navigation_page.dart';
import 'pages/profile_setup_page.dart';
import 'pages/banned_account_page.dart';
import 'services/GmailAuthService.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BookLink',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
        textTheme: GoogleFonts.robotoTextTheme(),
      ),
      home: const AuthWrapper(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = GmailAuthService();

    return StreamBuilder(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        // Show loading while checking auth state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // If user is not logged in, allow guest browsing
        if (!snapshot.hasData || snapshot.data == null) {
          return const MainNavigationPage(isGuest: true);
        }

        // User is logged in - check if profile exists
        final user = snapshot.data!;
        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get(),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            // If profile doesn't exist, show profile setup
            if (!profileSnapshot.hasData || !profileSnapshot.data!.exists) {
              return const ProfileSetupPage();
            }

            // Check if user is banned
            final userData = profileSnapshot.data!.data() as Map<String, dynamic>;
            final isBanned = userData['isBanned'] ?? false;
            
            if (isBanned) {
              // User is banned - show banned account page
              final banReason = userData['banReason'] ?? 'Your account has been banned.';
              return BannedAccountPage(
                userId: user.uid,
                banReason: banReason,
              );
            }

            // Profile exists and user is not banned - show main app
            return const MainNavigationPage(isGuest: false);
          },
        );
      },
    );
  }
}
