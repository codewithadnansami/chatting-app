import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';
import '../services/location_service.dart';
import '../models/user_model.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  final UserService _userService = UserService();
  final LocationService _locationService = LocationService();
  User? _user;
  UserModel? _userModel; // Cached Firestore data
  bool _isLoading = false;

  User? get user => _user;
  UserModel? get userModel => _userModel;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;
  
  // A profile is complete only if we have the document and these fields are filled
  bool get isProfileComplete => _userModel != null && 
                                _userModel!.city != null && 
                                _userModel!.state != null && 
                                _userModel!.username != null;

  AuthProvider() {
    _authService.user.listen((User? user) {
      if (_user?.uid != user?.uid) {
        _user = user;
        print("Auth State Changed: User is ${user?.uid}");
        if (user != null) {
          notifyListeners();
          _fetchUserModel(user.uid);
        } else {
          _userModel = null;
          notifyListeners();
        }
      }
    });
  }

  Future<void> _fetchUserModel(String uid) async {
    try {
      print("Fetching user model for: $uid");
      final model = await _userService.getUser(uid).timeout(const Duration(seconds: 5));
      _userModel = model;
      print("User model fetched: ${model != null ? 'Found' : 'Not Found'}");
    } catch (e) {
      print("Error fetching user model: $e");
      _userModel = null;
    } finally {
      notifyListeners();
    }
  }

  Future<void> refreshUserData() async {
    if (_user != null) {
      await _fetchUserModel(_user!.uid);
    }
  }

  Future<void> signInWithGoogle() async {
    _setLoading(true);
    try {
      print("Starting Google Sign-In...");
      final credential = await _authService.signInWithGoogle();
      if (credential?.user != null) {
        print("Google Sign-In Success: ${credential!.user!.uid}");
        _user = credential!.user;
        notifyListeners(); // Notify immediately so UI can react
        _fetchUserModel(credential.user!.uid);
      }
    } catch (e) {
      print("SignInWithGoogle Error: $e");
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signIn(String email, String password) async {
    _setLoading(true);
    try {
      final credential = await _authService.signIn(email, password);
      if (credential?.user != null) {
        _user = credential!.user;
        notifyListeners();
        _fetchUserModel(credential.user!.uid);
      }
    } catch (e) {
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> register(String email, String password) async {
    _setLoading(true);
    try {
      final credential = await _authService.register(email, password);
      if (credential?.user != null) {
        _user = credential!.user;
        notifyListeners();
        _fetchUserModel(credential.user!.uid);
      }
    } catch (e) {
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _user = null;
    _userModel = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
