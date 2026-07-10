import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

typedef AuthPostOverride = Future<http.Response> Function(
  Uri url, {
  Map<String, String>? headers,
  Object? body,
});

class AuthService extends ChangeNotifier {
  static final AuthService instance = AuthService._internal();
  AuthService._internal();

  static const String baseUrl = 'https://us-central1-tradeworksai-senthil-dev-env.cloudfunctions.net/';

  SharedPreferences? _prefs;
  bool _isAuthenticated = false;
  String? _userId;
  String? _userEmail;
  String? _userName;
  AuthPostOverride? _postOverride;

  bool get isAuthenticated => _isAuthenticated;
  bool get isDemoMode => false;
  String? get userId => _userId;
  String? get userEmail => _userEmail;
  String? get userName => _userName;

  Future<void> loadSession() async {
    _prefs = await SharedPreferences.getInstance();
    _isAuthenticated = _prefs?.getBool('isAuthenticated') ?? false;
    _userId = _prefs?.getString('userId');
    _userEmail = _prefs?.getString('userEmail');
    _userName = _prefs?.getString('userName');
    await _prefs?.remove('isDemoMode');
    notifyListeners();
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    if (kDebugMode) {
      print('AuthService: Attempting login for email: "$email" (password length: ${password.length})');
      print('AuthService: Request URL: ${baseUrl}email-signin-v2-supabase');
    }

    final response = await (_postOverride ?? http.post)(
      Uri.parse('${baseUrl}email-signin-v2-supabase'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    if (kDebugMode) {
      print('AuthService: Response Status: ${response.statusCode}');
      print('AuthService: Response Body: "${response.body}"');
    }

    if (response.body.isEmpty) {
      throw Exception('Empty response from server.');
    }

    final data = jsonDecode(response.body);
    if (data is! Map<String, dynamic>) {
      throw Exception('Invalid response from sign-in service.');
    }
    if (response.statusCode >= 400 || data['success'] != true) {
      throw Exception(data['error'] ?? 'Invalid email or password.');
    }

    final id = data['userId']?.toString() ?? 
               data['id']?.toString() ?? 
               data['data']?['userId']?.toString();

    if (id == null) {
      throw Exception('User ID could not be resolved from auth response.');
    }

    // Ensure they have the contractor role
    bool isContractor = false;
    final roles = data['role_assigned'];
    if (roles is List) {
      isContractor = roles.contains('contractor');
    } else if (roles != null) {
      isContractor = roles.toString() == 'contractor';
    }

    if (!isContractor) {
      throw Exception('This account is not authorized as a TradeWorks Contractor.');
    }

    await _saveSession(
      userId: id,
      email: data['email'] ?? email,
      name: data['name'] ?? data['given_name'] ?? 'Contractor Pro',
      isDemo: false,
    );
  }

  Future<void> enterDemoMode() async =>
      throw UnsupportedError('Demo mode has been disabled for this app.');

  Future<void> _saveSession({
    required String userId,
    required String email,
    required String name,
    required bool isDemo,
  }) async {
    _userId = userId;
    _userEmail = email;
    _userName = name;
    _isAuthenticated = true;

    if (_prefs == null) {
      _prefs = await SharedPreferences.getInstance();
    }
    await _prefs?.setBool('isAuthenticated', true);
    await _prefs?.remove('isDemoMode');
    await _prefs?.setString('userId', userId);
    await _prefs?.setString('userEmail', email);
    await _prefs?.setString('userName', name);

    notifyListeners();
  }

  Future<void> logout() async {
    _userId = null;
    _userEmail = null;
    _userName = null;
    _isAuthenticated = false;

    if (_prefs == null) {
      _prefs = await SharedPreferences.getInstance();
    }
    await _prefs?.clear();
    notifyListeners();
  }

  // Trigger past-due billing simulation for manual verification
  void setMembershipPastDue(bool isPastDue) {}

  @visibleForTesting
  void debugSetPostOverride(AuthPostOverride? override) {
    _postOverride = override;
  }

  @visibleForTesting
  void debugSetSession({
    required String userId,
    required String email,
    required String name,
    bool isAuthenticated = true,
  }) {
    _userId = userId;
    _userEmail = email;
    _userName = name;
    _isAuthenticated = isAuthenticated;
  }

  @visibleForTesting
  void debugReset() {
    _prefs = null;
    _isAuthenticated = false;
    _userId = null;
    _userEmail = null;
    _userName = null;
    _postOverride = null;
  }
}
