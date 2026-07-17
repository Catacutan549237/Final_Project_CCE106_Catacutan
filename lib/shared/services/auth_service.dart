import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/employee.dart';

class AuthService {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _googleSignIn = GoogleSignIn(
    clientId: '784137973502-f5pujtrf9d3fig9r859oeat01oujku4p.apps.googleusercontent.com',
  );

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Email + Password — must be pre-registered in Firestore
  Future<Employee?> signIn(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return _requireRegisteredEmployee(cred.user!);
  }

  // Google Sign-In — must be pre-registered by admin in Firestore
  Future<Employee?> signInWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null; // user cancelled

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final cred = await _auth.signInWithCredential(credential);

    // Check if this email/UID is pre-registered by admin
    final employee = await _requireRegisteredEmployee(cred.user!);

    if (employee == null) {
      // Not registered — sign out immediately
      await _googleSignIn.signOut();
      await _auth.signOut();
      throw UnregisteredEmployeeException(cred.user!.email ?? '');
    }

    return employee;
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  Future<Employee?> fetchCurrentEmployee() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return _fetchEmployeeByUid(user.uid) ??
        await _fetchEmployeeByEmail(user.email ?? '');
  }

  /// Looks up the employee doc — does NOT create one automatically.
  /// Returns null if the email is not pre-registered by an admin.
  Future<Employee?> _requireRegisteredEmployee(User user) async {
    // First try by UID (fastest path — returning users)
    final byUid = await _fetchEmployeeByUid(user.uid);
    if (byUid != null) return byUid;

    // Then try by email (first Google sign-in — admin pre-created doc by email)
    final byEmail = await _fetchEmployeeByEmail(user.email ?? '');
    if (byEmail != null) {
      final finalName = byEmail.name.isEmpty ? (user.displayName ?? 'Staff') : byEmail.name;

      // Link the UID to the existing doc so future lookups are fast
      await _firestore.collection('employees').doc(byEmail.uid).update({
        'linked_uid': user.uid,
        'name': finalName,
        'pre_registered': false,
      });
      // Also create/update using the Auth UID as doc ID for fast future reads
      final docData = byEmail.toFirestore()
        ..['uid'] = user.uid
        ..['name'] = finalName
        ..['pre_registered'] = false;

      await _firestore.collection('employees').doc(user.uid).set(
        docData,
        SetOptions(merge: true),
      );
      return byEmail.copyWith(uid: user.uid, name: finalName);
    }

    // Not registered — access denied
    return null;
  }

  Future<Employee?> _fetchEmployeeByUid(String uid) async {
    final doc = await _firestore.collection('employees').doc(uid).get();
    if (!doc.exists) return null;
    final data = doc.data()!;
    if (data['active'] == false) {
      throw DeactivatedEmployeeException();
    }
    return Employee.fromFirestore(doc);
  }

  Future<Employee?> _fetchEmployeeByEmail(String email) async {
    if (email.isEmpty) return null;
    final snap = await _firestore
        .collection('employees')
        .where('email', isEqualTo: email)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    final doc = snap.docs.first;
    final data = doc.data();
    if (data['active'] == false) {
      throw DeactivatedEmployeeException();
    }
    return Employee.fromFirestore(doc);
  }

  Future<void> signUpEmployee({
    required String email,
    required String password,
    required String name,
  }) async {
    final invitedDoc = await _fetchEmployeeByEmail(email);
    if (invitedDoc == null) {
      throw Exception('This email has not been invited by the manager.');
    }

    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final batch = _firestore.batch();
    
    batch.set(_firestore.collection('employees').doc(cred.user!.uid), {
      'uid': cred.user!.uid,
      'name': name,
      'email': email,
      'role': invitedDoc.role,
      'active': true,
      'pre_registered': false,
    }, SetOptions(merge: true));

    final preRegDocId = email.replaceAll('.', '_').replaceAll('@', '__');
    batch.delete(_firestore.collection('employees').doc(preRegDocId));

    await batch.commit();
  }

  // Admin-only: create an employee (email/password)
  Future<void> createEmployee({
    required String email,
    required String password,
    required String name,
    required String role,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await _firestore.collection('employees').doc(cred.user!.uid).set({
      'name': name,
      'email': email,
      'role': role,
      'active': true,
    });
  }

  // Admin pre-registers a Google employee by email (no password needed)
  Future<void> preRegisterEmployee({
    required String email,
    required String name,
    required String role,
  }) async {
    // Use email as doc ID for pre-registration (UID unknown until first sign-in)
    final docId = email.replaceAll('.', '_').replaceAll('@', '__');
    await _firestore.collection('employees').doc(docId).set({
      'name': name,
      'email': email,
      'role': role,
      'active': true,
      'pre_registered': true,
    });
  }
}

class UnregisteredEmployeeException implements Exception {
  final String email;
  UnregisteredEmployeeException(this.email);

  @override
  String toString() => 'Email $email is not registered by the manager.';
}

class DeactivatedEmployeeException implements Exception {
  @override
  String toString() => 'This account has been deactivated.';
}
