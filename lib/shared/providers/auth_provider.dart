import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/employee.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  final FirestoreService _fs;

  Employee? _employee;
  bool _loading = true;
  String? _error;

  AuthProvider(this._authService, this._fs) {
    _authService.authStateChanges.listen(_onAuthChange);
  }

  Employee? get employee => _employee;
  bool get loading => _loading;
  String? get error => _error;
  bool get isAuthenticated => _employee != null;
  bool get isManager => _employee?.isManager ?? false;

  Future<void> _onAuthChange(User? user) async {
    if (user == null) {
      _employee = null;
      _loading = false;
      notifyListeners();
      return;
    }
    try {
      _employee = await _authService.fetchCurrentEmployee();
      final token = await NotificationService.getToken();
      if (token != null) await _fs.updateFcmToken(user.uid, token);
    } catch (_) {
      _employee = null;
    }
    _loading = false;
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) async {
    _error = null;
    _loading = true;
    notifyListeners();
    try {
      _employee = await _authService.signIn(email, password);
      _loading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-credential' || e.code == 'user-not-found' || e.code == 'wrong-password') {
        _error = 'Invalid email or password.';
      } else {
        _error = e.message;
      }
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    _error = null;
    _loading = true;
    notifyListeners();
    try {
      _employee = await _authService.signInWithGoogle();
      _loading = false;
      notifyListeners();
      return _employee != null;
    } on FirebaseAuthException catch (e) {
      _error = e.message;
      _loading = false;
      notifyListeners();
      return false;
    } on UnregisteredEmployeeException catch (e) {
      _error = 'Your account (${e.email}) has not been registered by the manager yet. Ask your manager to add you in the Employees screen.';
      _loading = false;
      notifyListeners();
      return false;
    } on DeactivatedEmployeeException {
      _error = 'Your account has been deactivated. Contact your manager.';
      _loading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _employee = null;
    notifyListeners();
  }
}
