import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:komotia/shared/models/barang_model.dart';
import 'package:komotia/shared/service/api_service.dart';

class WishlistService {
  Future<Map<String, String>> _getHeaders() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    final String? token = prefs.getString('token');

    return <String, String>{
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Map<String, dynamic> _decodeMap(String body) {
    if (body.trim().isEmpty) {
      return <String, dynamic>{};
    }

    try {
      final dynamic decoded = jsonDecode(body);

      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (error) {
      debugPrint('Respons wishlist bukan JSON: $error');
    }

    return <String, dynamic>{};
  }

  Future<List<BarangModel>> getWishlist(int userId) async {
    try {
      final http.Response response = await http.get(
        Uri.parse(
          '${ApiService.baseUrl}/'
          'wishlists/user/$userId',
        ),
        headers: await _getHeaders(),
      );

      debugPrint(
        'Get Wishlist Status: '
        '${response.statusCode}',
      );

      debugPrint(
        'Get Wishlist Body: '
        '${response.body}',
      );

      if (response.statusCode != 200) {
        return <BarangModel>[];
      }

      final Map<String, dynamic> data = _decodeMap(response.body);

      final dynamic rawWishlist = data['wishlist'];

      if (rawWishlist is! List) {
        return <BarangModel>[];
      }

      return rawWishlist.whereType<Map>().map((Map<dynamic, dynamic> product) {
        return BarangModel.fromJson(Map<String, dynamic>.from(product));
      }).toList();
    } catch (error) {
      debugPrint('Error Get Wishlist: $error');

      return <BarangModel>[];
    }
  }

  Future<bool> isWishlisted({
    required int userId,
    required int productId,
  }) async {
    try {
      final http.Response response = await http.get(
        Uri.parse(
          '${ApiService.baseUrl}/'
          'wishlists/user/$userId/'
          'product/$productId',
        ),
        headers: await _getHeaders(),
      );

      if (response.statusCode != 200) {
        return false;
      }

      final Map<String, dynamic> data = _decodeMap(response.body);

      return data['is_wishlisted'] == true || data['is_wishlisted'] == 1;
    } catch (error) {
      debugPrint('Error Check Wishlist: $error');

      return false;
    }
  }

  Future<Map<String, dynamic>> addWishlist({
    required int userId,
    required int productId,
  }) async {
    try {
      final http.Response response = await http.post(
        Uri.parse(
          '${ApiService.baseUrl}/'
          'wishlists',
        ),
        headers: await _getHeaders(),
        body: jsonEncode(<String, dynamic>{
          'id_user': userId,
          'id_product': productId,
        }),
      );

      final Map<String, dynamic> data = _decodeMap(response.body);

      return <String, dynamic>{
        ...data,
        'success': response.statusCode == 200 || response.statusCode == 201,
      };
    } catch (error) {
      return <String, dynamic>{
        'success': false,
        'message':
            'Produk gagal ditambahkan ke wishlist: '
            '$error',
      };
    }
  }

  Future<Map<String, dynamic>> removeWishlist({
    required int userId,
    required int productId,
  }) async {
    try {
      final http.Response response = await http.delete(
        Uri.parse(
          '${ApiService.baseUrl}/'
          'wishlists/user/$userId/'
          'product/$productId',
        ),
        headers: await _getHeaders(),
      );

      final Map<String, dynamic> data = _decodeMap(response.body);

      return <String, dynamic>{...data, 'success': response.statusCode == 200};
    } catch (error) {
      return <String, dynamic>{
        'success': false,
        'message':
            'Produk gagal dihapus dari wishlist: '
            '$error',
      };
    }
  }

  Future<Map<String, dynamic>> clearWishlist(int userId) async {
    try {
      final http.Response response = await http.delete(
        Uri.parse(
          '${ApiService.baseUrl}/'
          'wishlists/user/$userId',
        ),
        headers: await _getHeaders(),
      );

      final Map<String, dynamic> data = _decodeMap(response.body);

      return <String, dynamic>{...data, 'success': response.statusCode == 200};
    } catch (error) {
      return <String, dynamic>{
        'success': false,
        'message':
            'Wishlist gagal dikosongkan: '
            '$error',
      };
    }
  }
}
