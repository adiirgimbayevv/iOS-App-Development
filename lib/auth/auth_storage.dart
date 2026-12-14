import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/models.dart';
import '../core/supabase_service.dart';

class AuthStorage {
  final SupabaseService _supabase = SupabaseService();
  static const _usersKey = 'registered_users_json';
  static const _legacyUsersKey = 'registered_users';
  static const _sessionUserKey = 'session_user_json';
  static const _sessionEmailKey = 'session_email';
  static const _secureSessionKey = 'secure_session_user_json';
  static const _secureTokenKey = 'secure_auth_token';

  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<SharedPreferences> _prefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return prefs;
  }

  Future<String?> getAuthToken() async {
    try {
      return await _secureStorage.read(key: _secureTokenKey);
    } catch (_) {
      return null;
    }
  }

  Future<List<AppUser>> getUsers() async {
    final prefs = await _prefs();

    final jsonBlob = prefs.getString(_usersKey);
    if (jsonBlob != null && jsonBlob.isNotEmpty) {
      final decoded = jsonDecode(jsonBlob);
      if (decoded is List) {
        return decoded
            .map((item) => AppUser.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
      }
    }

    final legacy = prefs.getStringList(_legacyUsersKey) ?? [];
    if (legacy.isEmpty) return [];

    final users = legacy
        .map((item) => AppUser.fromJson(jsonDecode(item) as Map<String, dynamic>))
        .toList();
    await _saveUsers(users);
    await prefs.remove(_legacyUsersKey);
    return users;
  }

  Future<AppUser?> getCurrentUser() async {
    try {
      final secureSession = await _secureStorage.read(key: _secureSessionKey);
      if (secureSession != null && secureSession.isNotEmpty) {
        return AppUser.fromJson(
          jsonDecode(secureSession) as Map<String, dynamic>,
        );
      }
    } catch (_) {}

    final prefs = await _prefs();

    final sessionJson = prefs.getString(_sessionUserKey);
    if (sessionJson != null && sessionJson.isNotEmpty) {
      try {
        final user = AppUser.fromJson(
          jsonDecode(sessionJson) as Map<String, dynamic>,
        );
        await _setSession(user);
        return user;
      } catch (_) {}
    }

    final sessionEmail = prefs.getString(_sessionEmailKey);
    if (sessionEmail == null || sessionEmail.isEmpty) return null;

    final users = await getUsers();
    for (final user in users) {
      if (user.email.toLowerCase() == sessionEmail.toLowerCase()) {
        await _setSession(user);
        return user;
      }
    }

    await logout();
    return null;
  }

  Future<String?> register(AppUser user) async {
    try {
      final remote = await _supabase.fetchUserByEmail(user.email);
      if (remote != null) {
        return 'An account with this email already exists. Please log in.';
      }
      await _supabase.upsertUser(user);
    } catch (_) {}

    final users = await getUsers();
    final exists = users.any(
      (u) => u.email.toLowerCase() == user.email.toLowerCase(),
    );
    if (!exists) {
      users.add(user);
      await _saveUsers(users);
    }
    await _setSession(user);
    return null;
  }

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      final remoteUser = await _supabase.fetchUserByEmail(email);
      if (remoteUser != null) {
        if (remoteUser.password != password) {
          return 'Incorrect password.';
        }
        await _setSession(remoteUser);
        return null;
      }
    } catch (_) {}

    final users = await getUsers();
    AppUser? found;
    for (final user in users) {
      if (user.email.toLowerCase() == email.trim().toLowerCase()) {
        found = user;
        break;
      }
    }

    if (found == null) {
      return 'No account found with this email. Please register first.';
    }
    if (found.password != password) {
      return 'Incorrect password.';
    }

    await _setSession(found);
    return null;
  }

  Future<void> logout() async {
    try {
      await _secureStorage.delete(key: _secureSessionKey);
      await _secureStorage.delete(key: _secureTokenKey);
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionUserKey);
    await prefs.remove(_sessionEmailKey);
  }

  Future<void> _setSession(AppUser user) async {
    final encodedUser = jsonEncode(user.toJson());
    final token = base64UrlEncode(
      utf8.encode('${user.email}:${DateTime.now().millisecondsSinceEpoch}'),
    );
    try {
      await _secureStorage.write(key: _secureSessionKey, value: encodedUser);
      await _secureStorage.write(key: _secureTokenKey, value: token);
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    final okUser = await prefs.setString(_sessionUserKey, encodedUser);
    final okEmail = await prefs.setString(_sessionEmailKey, user.email);
    if (!okUser || !okEmail) {
      throw StateError('Failed to persist session');
    }
  }

  Future<void> _saveUsers(List<AppUser> users) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode(users.map((u) => u.toJson()).toList());
    final ok = await prefs.setString(_usersKey, payload);
    if (!ok) {
      throw StateError('Failed to persist users');
    }
  }
}
