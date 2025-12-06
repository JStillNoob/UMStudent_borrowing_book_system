import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GmailAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // REPLACE THIS with your actual school domain
  final String _requiredDomain = 'umindanao.edu.ph';

  late final GoogleSignIn _googleSignIn;

  GmailAuthService() {
    _googleSignIn = GoogleSignIn(hostedDomain: _requiredDomain);
  }

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Auth state changes stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<User?> signInWithSchoolGoogle() async {
    try {
      // Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        // The user closed the popup without signing in
        return null;
      }

      // 2. SECURITY CHECK: Even if they bypass the UI, we check the email string
      if (!googleUser.email.endsWith('@$_requiredDomain')) {
        await _googleSignIn.signOut(); // Logout immediately
        throw Exception(
          'Wrong Domain: You must use your $_requiredDomain email.',
        );
      }

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Create a new credential
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase
      final UserCredential userCredential = await _auth.signInWithCredential(
        credential,
      );

      return userCredential.user;
    } catch (e) {
      print("Error during login: $e");
      rethrow; // Pass error up to be handled by UI
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }
}
