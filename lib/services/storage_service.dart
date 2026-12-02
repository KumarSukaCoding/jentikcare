import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pengaturan ringan (profil, tema, status login) via SharedPreferences.
/// Data pemeriksaan disimpan di SQLite (lihat DatabaseService).
class StorageService {
  static const _nameKey = 'nama_kader';
  static const _regionKey = 'wilayah';
  static const _themeKey = 'tema';
  static const _loginKey = 'status_login';
  static const _accountsKey = 'akun_lokal';
  static const _accountCacheVersionKey = 'account_cache_version';
  static const _accountCacheVersion = 2;
  static const _passwordIterations = 100000;

  /// Hapus sesi akun tunggal sebelumnya satu kali saat berpindah ke akun lokal.
  static Future<void> clearPreviousAccountCache() async {
    final prefs = await SharedPreferences.getInstance();
    final version = prefs.getInt(_accountCacheVersionKey) ?? 0;
    if (version >= _accountCacheVersion) return;
    await prefs.remove(_nameKey);
    await prefs.remove(_regionKey);
    await prefs.remove(_loginKey);
    await prefs.setInt(_accountCacheVersionKey, _accountCacheVersion);
  }

  static Future<void> saveProfile(String name, String region) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, name);
    await prefs.setString(_regionKey, region);
  }

  static Future<String> getName() async =>
      (await SharedPreferences.getInstance()).getString(_nameKey) ?? '';

  static Future<String> getRegion() async =>
      (await SharedPreferences.getInstance()).getString(_regionKey) ?? '';

  static Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }

  static Future<ThemeMode> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(_themeKey);
    return ThemeMode.values.firstWhere(
      (m) => m.name == v,
      orElse: () => ThemeMode.light,
    );
  }

  static Future<bool> isLoggedIn() async =>
      (await SharedPreferences.getInstance()).getBool(_loginKey) ?? false;

  static Future<List<Map<String, dynamic>>> _getAccounts(
    SharedPreferences prefs,
  ) async {
    final stored = prefs.getString(_accountsKey);
    if (stored == null || stored.isEmpty) return [];
    final decoded = jsonDecode(stored);
    if (decoded is! List) {
      throw const FormatException('Data akun lokal tidak valid.');
    }
    return decoded.map((entry) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('Data akun lokal tidak valid.');
      }
      return entry;
    }).toList();
  }

  static Future<bool> hasAccount(String username) async {
    final normalized = username.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    final accounts = await _getAccounts(prefs);
    return accounts.any(
      (account) => (account['username'] as String).toLowerCase() == normalized,
    );
  }

  static Future<String> _passwordHash(String password, List<int> salt) async {
    final hmac = Hmac(sha256, utf8.encode(password));
    var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final result = List<int>.from(block);
    for (var round = 1; round < _passwordIterations; round++) {
      block = hmac.convert(block).bytes;
      for (var i = 0; i < result.length; i++) {
        result[i] ^= block[i];
      }
      if (round % 2000 == 0) {
        await Future<void>.delayed(Duration.zero);
      }
    }
    return base64Encode(result);
  }

  static Future<void> _startSession(
    SharedPreferences prefs,
    String username,
  ) async {
    await prefs.setBool(_loginKey, true);
    await prefs.setString(_nameKey, username);
  }

  static Future<void> startFirebaseSession(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await _startSession(prefs, email.trim());
  }

  /// Buat akun lokal; password disimpan sebagai hash bersalt, bukan teks biasa.
  static Future<bool> register(String username, String password) async {
    final name = username.trim();
    if (name.length < 3 || password.length < 6) return false;
    final prefs = await SharedPreferences.getInstance();
    final accounts = await _getAccounts(prefs);
    if (accounts.any(
      (account) => (account['username'] as String).toLowerCase() ==
          name.toLowerCase(),
    )) {
      return false;
    }

    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    accounts.add({
      'username': name,
      'salt': base64Encode(salt),
      'password_hash': await _passwordHash(password, salt),
    });
    await prefs.setString(_accountsKey, jsonEncode(accounts));
    await _startSession(prefs, name);
    return true;
  }

  static Future<bool> login(String username, String password) async {
    final prefs = await SharedPreferences.getInstance();
    final name = username.trim();
    final accounts = await _getAccounts(prefs);
    for (final account in accounts) {
      if ((account['username'] as String).toLowerCase() != name.toLowerCase()) {
        continue;
      }
      final salt = base64Decode(account['salt'] as String);
      final expectedHash = account['password_hash'] as String;
      final actualHash = await _passwordHash(password, salt);
      if (actualHash != expectedHash) return false;
      await _startSession(prefs, name);
      return true;
    }
    return false;
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_loginKey, false);
  }
}
