import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider extends ChangeNotifier {
  String? _username;
  int? _userId;
  String? _role;
  String? _fotoProfil;
  bool _isLoggedIn = false;

  String? get username => _username;
  int? get userId => _userId;
  String? get role => _role;
  String? get fotoProfil => _fotoProfil;
  bool get isLoggedIn => _isLoggedIn;

  /// Memuat data pengguna dari SharedPreferences ketika aplikasi dibuka.
  Future<void> loadUserFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();

    final String? nama = prefs.getString('username');
    final int? id = prefs.getInt('userId');
    final String? roleUser = prefs.getString('role');
    final String? foto = prefs.getString('fotoProfil');

    /*
     * Backend Komotia saat ini belum mengirim token JWT.
     * Karena itu, status login diperiksa dari username yang tersimpan.
     */
    if (nama != null && nama.trim().isNotEmpty) {
      _isLoggedIn = true;
      _username = nama;
      _userId = id;
      _role = roleUser;
      _fotoProfil = foto;
    } else {
      _isLoggedIn = false;
      _username = null;
      _userId = null;
      _role = null;
      _fotoProfil = null;
    }

    notifyListeners();
  }

  /// Menyimpan data pengguna setelah login berhasil.
  Future<void> setLoggedIn(
    String username, {
    int? userId,
    String? role,
    String? fotoProfil,
  }) async {
    _isLoggedIn = true;
    _username = username;
    _userId = userId;
    _role = role;
    _fotoProfil = fotoProfil;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('username', username);

    if (userId != null) {
      await prefs.setInt('userId', userId);
    } else {
      await prefs.remove('userId');
    }

    if (role != null && role.trim().isNotEmpty) {
      await prefs.setString('role', role);
    } else {
      await prefs.remove('role');
    }

    if (fotoProfil != null && fotoProfil.trim().isNotEmpty) {
      await prefs.setString('fotoProfil', fotoProfil);
    } else {
      await prefs.remove('fotoProfil');
    }

    notifyListeners();
  }

  /// Memperbarui foto profil setelah upload berhasil.
  Future<void> updateFotoProfil(String fotoProfil) async {
    _fotoProfil = fotoProfil;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fotoProfil', fotoProfil);

    notifyListeners();
  }

  /// Menghapus foto profil lokal jika diperlukan.
  Future<void> clearFotoProfil() async {
    _fotoProfil = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('fotoProfil');

    notifyListeners();
  }

  /// Memperbarui role, misalnya saat pengguna menjadi penjual.
  Future<void> updateRole(String newRole) async {
    _role = newRole;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('role', newRole);

    notifyListeners();
  }

  /// Menghapus seluruh data pengguna ketika logout.
  Future<void> logout() async {
    _isLoggedIn = false;
    _username = null;
    _userId = null;
    _role = null;
    _fotoProfil = null;

    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('token');
    await prefs.remove('username');
    await prefs.remove('userId');
    await prefs.remove('role');
    await prefs.remove('fotoProfil');

    notifyListeners();
  }
}
