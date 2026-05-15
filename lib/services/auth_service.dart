import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get user => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<UserCredential?> registerWithEmailAndPassword({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required String accountType,
  }) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      User? user = result.user;
      
      if (user != null) {
        String role = 'customer';
        String requestedRole = 'customer';
        bool setStoreId = false;

        switch (accountType) {
          case 'Store Owner':
            role = 'storeOwner';
            requestedRole = 'storeOwner';
            setStoreId = true;
            break;
          case 'Driver':
            role = 'driver';
            requestedRole = 'driver';
            break;
          case 'Other':
            role = 'customer';
            requestedRole = 'other';
            break;
          case 'Customer':
          default:
            role = 'customer';
            requestedRole = 'customer';
            break;
        }

        Map<String, dynamic> userData = {
          'uid': user.uid,
          'fullName': fullName,
          'email': email,
          'phone': phone,
          'role': role,
          'requestedRole': requestedRole,
          'status': 'active',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        };

        if (setStoreId) {
          userData['storeId'] = null;
        }

        await _firestore.collection('users').doc(user.uid).set(userData);
      }
      return result;
    } catch (e) {
      print(e.toString());
      rethrow;
    }
  }

  Future<UserCredential?> signInWithEmailAndPassword(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      print(e.toString());
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      return await _auth.signOut();
    } catch (e) {
      print(e.toString());
      rethrow;
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      return await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      print(e.toString());
      rethrow;
    }
  }

  static String friendlyAuthError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-credential':
        case 'wrong-password':
          return 'Invalid email or password. Please try again.';
        case 'user-not-found':
          return 'No account found with this email.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'user-disabled':
          return 'This account has been disabled. Please contact support.';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';
        case 'network-request-failed':
          return 'Network error. Please check your internet connection.';
        case 'email-already-in-use':
          return 'This email is already registered. Please login instead.';
        case 'weak-password':
          return 'Password is too weak. Please use at least 6 characters.';
        case 'operation-not-allowed':
          return 'Email/password login is not enabled.';
      }
    }

    return 'Something went wrong. Please try again.';
  }
}
