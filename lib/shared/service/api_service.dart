import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // =====================================================
  // KONFIGURASI API
  // =====================================================

  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:3000';
    }

    return 'http://10.0.2.2:3000';
  }

  static String? getFileUrl(String? storedPath) {
    final String? path = storedPath?.trim();

    if (path == null || path.isEmpty) {
      return null;
    }

    final String lowerPath = path.toLowerCase();

    if (lowerPath == 'default.jpg' ||
        lowerPath == 'default.jpeg' ||
        lowerPath == 'default.png' ||
        lowerPath == 'null') {
      return null;
    }

    final Uri? uri = Uri.tryParse(path);

    if (uri != null && uri.hasScheme) {
      if (!kIsWeb && (uri.host == 'localhost' || uri.host == '127.0.0.1')) {
        return uri.replace(host: '10.0.2.2').toString();
      }

      return path;
    }

    final String normalizedPath = path.startsWith('/') ? path : '/$path';

    return '$baseUrl$normalizedPath';
  }

  static String? getProfileImageUrl(String? storedPath) {
    return getFileUrl(storedPath);
  }

  static String? getPaymentProofUrl(String? storedPath) {
    return getFileUrl(storedPath);
  }

  static String? getStoreLogoUrl(String? storedPath) {
    return getFileUrl(storedPath);
  }

  Future<Map<String, String>> _getHeaders() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    final String? token = prefs.getString('token');

    return <String, String>{
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Map<String, dynamic> _decodeResponseMap(String responseBody) {
    if (responseBody.trim().isEmpty) {
      return <String, dynamic>{};
    }

    try {
      final dynamic decoded = jsonDecode(responseBody);

      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (error) {
      debugPrint('Respons API bukan JSON: $error');
    }

    return <String, dynamic>{};
  }

  MediaType _getImageMediaType(String fileName) {
    final String lowerCaseName = fileName.toLowerCase();

    if (lowerCaseName.endsWith('.png')) {
      return MediaType('image', 'png');
    }

    if (lowerCaseName.endsWith('.webp')) {
      return MediaType('image', 'webp');
    }

    return MediaType('image', 'jpeg');
  }

  // =====================================================
  // REGISTER
  // =====================================================

  Future<bool> registerUser({
    required String nama,
    required String email,
    required String password,
    required String noTelp,
    required String alamat,
  }) async {
    try {
      final http.Response response = await http.post(
        Uri.parse('$baseUrl/users'),
        headers: const <String, String>{'Content-Type': 'application/json'},
        body: jsonEncode(<String, dynamic>{
          'nama': nama,
          'email': email,
          'password': password,
          'no_telp': noTelp,
          'alamat': alamat,
          'role': 'pembeli',
        }),
      );

      debugPrint(
        'Register Status: '
        '${response.statusCode}',
      );

      debugPrint(
        'Register Body: '
        '${response.body}',
      );

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (error) {
      debugPrint('Error Register: $error');

      return false;
    }
  }

  // =====================================================
  // LOGIN
  // =====================================================

  Future<Map<String, dynamic>> loginUser({
    required String email,
    required String password,
  }) async {
    try {
      final http.Response response = await http.post(
        Uri.parse('$baseUrl/users/login'),
        headers: const <String, String>{'Content-Type': 'application/json'},
        body: jsonEncode(<String, dynamic>{
          'email': email,
          'password': password,
        }),
      );

      debugPrint(
        'Login Status: '
        '${response.statusCode}',
      );

      debugPrint('Login Body: ${response.body}');

      final Map<String, dynamic> data = _decodeResponseMap(response.body);

      if (response.statusCode != 200) {
        return <String, dynamic>{
          'success': false,
          'nama': null,
          'userId': null,
          'role': null,
          'fotoProfil': null,
          'message':
              data['error']?.toString() ??
              data['message']?.toString() ??
              'Email atau password salah.',
        };
      }

      final dynamic rawUser = data['user'];

      final Map<String, dynamic> user = rawUser is Map
          ? Map<String, dynamic>.from(rawUser)
          : data;

      final String? nama =
          user['nama']?.toString() ??
          user['username']?.toString() ??
          data['nama']?.toString() ??
          data['username']?.toString();

      final dynamic rawUserId =
          user['id_user'] ?? user['id'] ?? data['id_user'] ?? data['id'];

      int? userId;

      if (rawUserId is int) {
        userId = rawUserId;
      } else if (rawUserId != null) {
        userId = int.tryParse(rawUserId.toString());
      }

      final String? role = user['role']?.toString() ?? data['role']?.toString();

      final String? fotoProfil =
          user['foto_profil']?.toString() ?? data['foto_profil']?.toString();

      final String? token = data['token']?.toString();

      final SharedPreferences prefs = await SharedPreferences.getInstance();

      if (token != null && token.isNotEmpty) {
        await prefs.setString('token', token);
      }

      if (userId != null) {
        await prefs.setInt('userId', userId);
      }

      return <String, dynamic>{
        'success': true,
        'nama': nama,
        'userId': userId,
        'role': role,
        'fotoProfil': fotoProfil,
        'message': data['message']?.toString() ?? 'Login berhasil.',
      };
    } catch (error) {
      debugPrint('Error Login: $error');

      return <String, dynamic>{
        'success': false,
        'nama': null,
        'userId': null,
        'role': null,
        'fotoProfil': null,
        'message':
            'Tidak dapat terhubung '
            'ke server: $error',
      };
    }
  }

  // =====================================================
  // FOTO PROFIL
  // =====================================================

  Future<Map<String, dynamic>> uploadProfilePhoto({
    required int userId,
    required XFile image,
  }) async {
    try {
      final http.MultipartRequest request = http.MultipartRequest(
        'POST',
        Uri.parse(
          '$baseUrl/users/'
          '$userId/foto-profil',
        ),
      );

      final SharedPreferences prefs = await SharedPreferences.getInstance();

      final String? token = prefs.getString('token');

      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      final List<int> imageBytes = await image.readAsBytes();

      request.files.add(
        http.MultipartFile.fromBytes(
          'foto',
          imageBytes,
          filename: image.name,
          contentType: _getImageMediaType(image.name),
        ),
      );

      final http.StreamedResponse streamedResponse = await request.send();

      final http.Response response = await http.Response.fromStream(
        streamedResponse,
      );

      debugPrint(
        'Upload Foto Status: '
        '${response.statusCode}',
      );

      debugPrint(
        'Upload Foto Body: '
        '${response.body}',
      );

      final Map<String, dynamic> data = _decodeResponseMap(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final String? fotoProfil = data['foto_profil']?.toString();

        return <String, dynamic>{
          'success': true,
          'message':
              data['message']?.toString() ??
              'Foto profil berhasil '
                  'diunggah.',
          'fotoProfil': fotoProfil,
          'fotoUrl':
              getProfileImageUrl(fotoProfil) ?? data['foto_url']?.toString(),
        };
      }

      return <String, dynamic>{
        'success': false,
        'message':
            data['error']?.toString() ??
            data['message']?.toString() ??
            'Foto profil gagal '
                'diunggah.',
      };
    } catch (error) {
      debugPrint(
        'Error Upload Foto Profil: '
        '$error',
      );

      return <String, dynamic>{
        'success': false,
        'message':
            'Terjadi kesalahan saat '
            'upload foto: $error',
      };
    }
  }

  Future<Map<String, dynamic>> deleteProfilePhoto({required int userId}) async {
    try {
      final http.Response response = await http.delete(
        Uri.parse(
          '$baseUrl/users/'
          '$userId/foto-profil',
        ),
        headers: await _getHeaders(),
      );

      final Map<String, dynamic> data = _decodeResponseMap(response.body);

      return <String, dynamic>{
        'success': response.statusCode == 200,
        'message':
            data['message']?.toString() ??
            data['error']?.toString() ??
            'Foto profil gagal dihapus.',
      };
    } catch (error) {
      return <String, dynamic>{
        'success': false,
        'message':
            'Terjadi kesalahan saat '
            'menghapus foto: $error',
      };
    }
  }

  // =====================================================
  // UPGRADE PENJUAL
  // =====================================================

  Future<Map<String, dynamic>> upgradeToSeller(int userId) async {
    try {
      final http.Response response = await http.patch(
        Uri.parse(
          '$baseUrl/users/'
          '$userId/upgrade-seller',
        ),
        headers: await _getHeaders(),
      );

      final Map<String, dynamic> data = _decodeResponseMap(response.body);

      if (response.statusCode == 200) {
        final dynamic rawUser = data['user'];

        String? role;

        if (rawUser is Map) {
          role = rawUser['role']?.toString();
        }

        return <String, dynamic>{
          'success': true,
          'message': data['message']?.toString() ?? 'Toko berhasil dibuat.',
          'role': role ?? 'penjual',
        };
      }

      return <String, dynamic>{
        'success': false,
        'message':
            data['message']?.toString() ??
            data['error']?.toString() ??
            'Gagal membuat toko.',
      };
    } catch (error) {
      return <String, dynamic>{
        'success': false,
        'message':
            'Tidak dapat terhubung '
            'ke server: $error',
      };
    }
  }

  // =====================================================
  // PRODUK
  // =====================================================

  Future<List<dynamic>> getBarang() async {
    try {
      final http.Response response = await http.get(
        Uri.parse('$baseUrl/products'),
        headers: await _getHeaders(),
      );

      if (response.statusCode == 200) {
        final dynamic decoded = jsonDecode(response.body);

        if (decoded is List) {
          return decoded;
        }
      }

      return <dynamic>[];
    } catch (error) {
      debugPrint('Error Get Barang: $error');

      return <dynamic>[];
    }
  }

  Future<List<dynamic>> getProductsBySeller(int userId) async {
    try {
      final http.Response response = await http.get(
        Uri.parse(
          '$baseUrl/products/'
          'seller/$userId',
        ),
        headers: await _getHeaders(),
      );

      if (response.statusCode == 200) {
        final dynamic decoded = jsonDecode(response.body);

        if (decoded is List) {
          return decoded;
        }

        if (decoded is Map && decoded['products'] is List) {
          return decoded['products'] as List<dynamic>;
        }
      }

      return <dynamic>[];
    } catch (error) {
      debugPrint(
        'Error Get Products By '
        'Seller: $error',
      );

      return <dynamic>[];
    }
  }

  Future<bool> addProduct(Map<String, dynamic> data) async {
    try {
      final http.Response response = await http.post(
        Uri.parse('$baseUrl/products'),
        headers: await _getHeaders(),
        body: jsonEncode(data),
      );

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (error) {
      debugPrint('Error Add Product: $error');

      return false;
    }
  }

  Future<bool> addBarang(Map<String, dynamic> dataBarang) {
    return addProduct(dataBarang);
  }

  Future<bool> updateBarang(
    int idProduct,
    Map<String, dynamic> dataBarang,
  ) async {
    try {
      final http.Response response = await http.put(
        Uri.parse('$baseUrl/products/$idProduct'),
        headers: await _getHeaders(),
        body: jsonEncode(dataBarang),
      );

      return response.statusCode == 200;
    } catch (error) {
      debugPrint('Error Update Barang: $error');

      return false;
    }
  }

  Future<bool> deleteBarang(int idProduct) async {
    try {
      final http.Response response = await http.delete(
        Uri.parse('$baseUrl/products/$idProduct'),
        headers: await _getHeaders(),
      );

      return response.statusCode == 200;
    } catch (error) {
      debugPrint('Error Delete Barang: $error');

      return false;
    }
  }

  // =====================================================
  // TRANSAKSI
  // =====================================================

  Future<int?> createTransaction({
    required int idUser,
    required double totalHarga,
    String? alamatPengiriman,
    String? metodePembayaran,
    String? catatan,
  }) async {
    try {
      final http.Response response = await http.post(
        Uri.parse('$baseUrl/transactions'),
        headers: await _getHeaders(),
        body: jsonEncode(<String, dynamic>{
          'id_user': idUser,
          'total_harga': totalHarga,
          'status': 'pending',
          'alamat_pengiriman': alamatPengiriman,
          'metode_pembayaran': metodePembayaran,
          'catatan': catatan,
        }),
      );

      debugPrint(
        'Create Transaction Status: '
        '${response.statusCode}',
      );

      debugPrint(
        'Create Transaction Body: '
        '${response.body}',
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> data = _decodeResponseMap(response.body);

        final dynamic rawId = data['id_transaction'];

        if (rawId is int) {
          return rawId;
        }

        return int.tryParse(rawId?.toString() ?? '');
      }

      return null;
    } catch (error) {
      debugPrint(
        'Error Create Transaction: '
        '$error',
      );

      return null;
    }
  }

  Future<Map<String, dynamic>?> getTransactionById(int idTransaction) async {
    try {
      final http.Response response = await http.get(
        Uri.parse(
          '$baseUrl/transactions/'
          '$idTransaction',
        ),
        headers: await _getHeaders(),
      );

      if (response.statusCode != 200) {
        return null;
      }

      final dynamic decoded = jsonDecode(response.body);

      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }

      return null;
    } catch (error) {
      debugPrint(
        'Error Get Transaction: '
        '$error',
      );

      return null;
    }
  }

  Future<List<dynamic>> getTransactionsByUser(int idUser) async {
    try {
      final http.Response response = await http.get(
        Uri.parse(
          '$baseUrl/transactions/'
          'user/$idUser',
        ),
        headers: await _getHeaders(),
      );

      if (response.statusCode != 200) {
        return <dynamic>[];
      }

      final dynamic decoded = jsonDecode(response.body);

      if (decoded is List) {
        return decoded;
      }

      if (decoded is Map && decoded['transactions'] is List) {
        return decoded['transactions'] as List<dynamic>;
      }

      return <dynamic>[];
    } catch (error) {
      debugPrint(
        'Error Get Transactions: '
        '$error',
      );

      return <dynamic>[];
    }
  }

  Future<List<Map<String, dynamic>>> getSellerOrders(int sellerId) async {
    try {
      final http.Response response = await http.get(
        Uri.parse(
          '$baseUrl/transactions/'
          'seller/$sellerId',
        ),
        headers: await _getHeaders(),
      );

      debugPrint(
        'Get Seller Orders Status: '
        '${response.statusCode}',
      );

      debugPrint(
        'Get Seller Orders Body: '
        '${response.body}',
      );

      if (response.statusCode != 200 || response.body.trim().isEmpty) {
        return <Map<String, dynamic>>[];
      }

      final dynamic decoded = jsonDecode(response.body);

      dynamic rawOrders;

      if (decoded is List) {
        rawOrders = decoded;
      } else if (decoded is Map) {
        rawOrders = decoded['orders'];
      }

      if (rawOrders is! List) {
        return <Map<String, dynamic>>[];
      }

      return rawOrders
          .whereType<Map>()
          .map(
            (Map<dynamic, dynamic> order) => Map<String, dynamic>.from(order),
          )
          .toList();
    } catch (error) {
      debugPrint(
        'Error Get Seller Orders: '
        '$error',
      );

      return <Map<String, dynamic>>[];
    }
  }

  Future<bool> updateTransactionStatus(int idTransaction, String status) async {
    try {
      final http.Response response = await http.patch(
        Uri.parse(
          '$baseUrl/transactions/'
          '$idTransaction/status',
        ),
        headers: await _getHeaders(),
        body: jsonEncode(<String, dynamic>{'status': status}),
      );

      debugPrint(
        'Update Transaction Status: '
        '${response.statusCode}',
      );

      debugPrint(
        'Update Transaction Body: '
        '${response.body}',
      );

      return response.statusCode == 200;
    } catch (error) {
      debugPrint(
        'Error Update Transaction '
        'Status: $error',
      );

      return false;
    }
  }

  // =====================================================
  // DETAIL TRANSAKSI
  // =====================================================

  Future<bool> createTransactionDetail({
    required int idTransaction,
    required int idProduct,
    required int jumlah,
    required double hargaSatuan,
    required double subtotal,
  }) async {
    try {
      final http.Response response = await http.post(
        Uri.parse(
          '$baseUrl/'
          'transaction-details',
        ),
        headers: await _getHeaders(),
        body: jsonEncode(<String, dynamic>{
          'id_transaction': idTransaction,
          'id_product': idProduct,
          'jumlah': jumlah,
          'harga_satuan': hargaSatuan,
          'subtotal': subtotal,
        }),
      );

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (error) {
      debugPrint(
        'Error Create Transaction '
        'Detail: $error',
      );

      return false;
    }
  }

  Future<List<dynamic>> getTransactionDetails(int idTransaction) async {
    try {
      final http.Response response = await http.get(
        Uri.parse(
          '$baseUrl/'
          'transaction-details/'
          'transaction/$idTransaction',
        ),
        headers: await _getHeaders(),
      );

      if (response.statusCode != 200) {
        return <dynamic>[];
      }

      final dynamic decoded = jsonDecode(response.body);

      if (decoded is List) {
        return decoded;
      }

      if (decoded is Map && decoded['details'] is List) {
        return decoded['details'] as List<dynamic>;
      }

      return <dynamic>[];
    } catch (error) {
      debugPrint(
        'Error Get Transaction '
        'Details: $error',
      );

      return <dynamic>[];
    }
  }

  // =====================================================
  // PEMBAYARAN
  // =====================================================

  Future<int?> createPayment({
    required int idTransaction,
    required double jumlahBayar,
    XFile? buktiTransfer,
  }) async {
    try {
      final http.MultipartRequest request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/payments'),
      );

      final SharedPreferences prefs = await SharedPreferences.getInstance();

      final String? token = prefs.getString('token');

      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      request.fields['id_transaction'] = idTransaction.toString();

      request.fields['jumlah_bayar'] = jumlahBayar.toString();

      request.fields['status_verifikasi'] = 'menunggu';

      if (buktiTransfer != null) {
        final List<int> fileBytes = await buktiTransfer.readAsBytes();

        request.files.add(
          http.MultipartFile.fromBytes(
            'bukti',
            fileBytes,
            filename: buktiTransfer.name,
            contentType: _getImageMediaType(buktiTransfer.name),
          ),
        );
      }

      final http.StreamedResponse streamedResponse = await request.send();

      final http.Response response = await http.Response.fromStream(
        streamedResponse,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> data = _decodeResponseMap(response.body);

        final dynamic rawId = data['id_payment'];

        if (rawId is int) {
          return rawId;
        }

        return int.tryParse(rawId?.toString() ?? '');
      }

      return null;
    } catch (error) {
      debugPrint(
        'Error Create Payment: '
        '$error',
      );

      return null;
    }
  }

  Future<Map<String, dynamic>?> getPaymentByTransaction(
    int idTransaction,
  ) async {
    try {
      final http.Response response = await http.get(
        Uri.parse(
          '$baseUrl/payments/'
          'transaction/$idTransaction',
        ),
        headers: await _getHeaders(),
      );

      if (response.statusCode != 200 || response.body.trim().isEmpty) {
        return null;
      }

      final dynamic decoded = jsonDecode(response.body);

      if (decoded is List) {
        if (decoded.isEmpty) {
          return null;
        }

        final dynamic first = decoded.first;

        if (first is Map) {
          return Map<String, dynamic>.from(first);
        }
      }

      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }

      return null;
    } catch (error) {
      debugPrint('Error Get Payment: $error');

      return null;
    }
  }

  Future<bool> updatePaymentStatus({
    required int idPayment,
    required String statusVerifikasi,
  }) async {
    try {
      final http.Response response = await http.patch(
        Uri.parse(
          '$baseUrl/payments/'
          '$idPayment/status',
        ),
        headers: await _getHeaders(),
        body: jsonEncode(<String, dynamic>{
          'status_verifikasi': statusVerifikasi,
        }),
      );

      return response.statusCode == 200;
    } catch (error) {
      debugPrint(
        'Error Update Payment Status: '
        '$error',
      );

      return false;
    }
  }

  // =====================================================
  // DATA PENGGUNA DAN TOKO
  // =====================================================

  Future<Map<String, dynamic>?> getUserById(int userId) async {
    try {
      final http.Response response = await http.get(
        Uri.parse('$baseUrl/users/$userId'),
        headers: await _getHeaders(),
      );

      debugPrint(
        'Get User Status: '
        '${response.statusCode}',
      );

      debugPrint(
        'Get User Body: '
        '${response.body}',
      );

      if (response.statusCode != 200 || response.body.trim().isEmpty) {
        return null;
      }

      final dynamic decoded = jsonDecode(response.body);

      if (decoded is Map) {
        final Map<String, dynamic> data = Map<String, dynamic>.from(decoded);

        if (data['user'] is Map) {
          return Map<String, dynamic>.from(data['user'] as Map);
        }

        return data;
      }

      return null;
    } catch (error) {
      debugPrint(
        'Error Get User By ID: '
        '$error',
      );

      return null;
    }
  }

  Future<Map<String, dynamic>> uploadStoreLogo({
    required int userId,
    required XFile image,
  }) async {
    try {
      final http.MultipartRequest request = http.MultipartRequest(
        'POST',
        Uri.parse(
          '$baseUrl/users/'
          '$userId/logo-toko',
        ),
      );

      final SharedPreferences prefs = await SharedPreferences.getInstance();

      final String? token = prefs.getString('token');

      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      final List<int> imageBytes = await image.readAsBytes();

      request.files.add(
        http.MultipartFile.fromBytes(
          'logo',
          imageBytes,
          filename: image.name,
          contentType: _getImageMediaType(image.name),
        ),
      );

      final http.StreamedResponse streamedResponse = await request.send();

      final http.Response response = await http.Response.fromStream(
        streamedResponse,
      );

      final Map<String, dynamic> data = _decodeResponseMap(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final String? logoToko = data['logo_toko']?.toString();

        return <String, dynamic>{
          'success': true,
          'message':
              data['message']?.toString() ??
              'Logo toko berhasil '
                  'diperbarui.',
          'logoToko': logoToko,
          'logoUrl': getStoreLogoUrl(logoToko) ?? data['logo_url']?.toString(),
        };
      }

      return <String, dynamic>{
        'success': false,
        'message':
            data['message']?.toString() ??
            data['error']?.toString() ??
            'Logo toko gagal diunggah.',
      };
    } catch (error) {
      return <String, dynamic>{
        'success': false,
        'message':
            'Terjadi kesalahan saat '
            'upload logo: $error',
      };
    }
  }

  Future<Map<String, dynamic>> deleteStoreLogo({required int userId}) async {
    try {
      final http.Response response = await http.delete(
        Uri.parse(
          '$baseUrl/users/'
          '$userId/logo-toko',
        ),
        headers: await _getHeaders(),
      );

      final Map<String, dynamic> data = _decodeResponseMap(response.body);

      return <String, dynamic>{
        'success': response.statusCode == 200,
        'message':
            data['message']?.toString() ??
            data['error']?.toString() ??
            'Logo toko gagal dihapus.',
      };
    } catch (error) {
      return <String, dynamic>{
        'success': false,
        'message':
            'Terjadi kesalahan saat '
            'menghapus logo: $error',
      };
    }
  }

  Future<Map<String, dynamic>> updateStoreSettings({
    required int userId,
    required String storeName,
    required String phone,
    required String address,
    required String description,
    required bool isStoreOpen,
  }) async {
    try {
      final http.Response response = await http.put(
        Uri.parse(
          '$baseUrl/users/'
          '$userId/store-settings',
        ),
        headers: await _getHeaders(),
        body: jsonEncode(<String, dynamic>{
          'nama_toko': storeName.trim(),
          'no_telp': phone.trim().isEmpty ? null : phone.trim(),
          'alamat': address.trim().isEmpty ? null : address.trim(),
          'deskripsi_toko': description.trim().isEmpty
              ? null
              : description.trim(),
          'status_toko': isStoreOpen ? 1 : 0,
        }),
      );

      final Map<String, dynamic> data = _decodeResponseMap(response.body);

      if (response.statusCode == 200) {
        final dynamic rawStore = data['store'] ?? data['user'];

        return <String, dynamic>{
          'success': true,
          'message':
              data['message']?.toString() ??
              'Pengaturan toko berhasil '
                  'disimpan.',
          'store': rawStore is Map ? Map<String, dynamic>.from(rawStore) : null,
        };
      }

      return <String, dynamic>{
        'success': false,
        'message':
            data['message']?.toString() ??
            data['error']?.toString() ??
            'Pengaturan toko gagal '
                'disimpan.',
      };
    } catch (error) {
      return <String, dynamic>{
        'success': false,
        'message':
            'Tidak dapat terhubung '
            'ke server: $error',
      };
    }
  }

  // =====================================================
  // LOGOUT
  // =====================================================

  Future<void> logoutUser() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await prefs.remove('token');
    await prefs.remove('userId');
  }
}
