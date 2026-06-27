import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:komotia/shared/service/api_service.dart';

class SellerBalanceService {
  Future<Map<String, String>> _getHeaders() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();

    final String? token = preferences.getString('token');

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
      debugPrint('Respons saldo bukan JSON: $error');
    }

    return <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getSummary(int sellerId) async {
    try {
      final http.Response response = await http.get(
        Uri.parse(
          '${ApiService.baseUrl}/'
          'seller-balance/'
          '$sellerId/summary',
        ),
        headers: await _getHeaders(),
      );

      final Map<String, dynamic> data = _decodeMap(response.body);

      if (response.statusCode == 200 && data['summary'] is Map) {
        return <String, dynamic>{
          'success': true,
          'summary': Map<String, dynamic>.from(data['summary'] as Map),
        };
      }

      return <String, dynamic>{
        'success': false,
        'message':
            data['message']?.toString() ?? 'Saldo penjualan gagal dimuat.',
      };
    } catch (error) {
      return <String, dynamic>{
        'success': false,
        'message':
            'Tidak dapat mengambil saldo: '
            '$error',
      };
    }
  }

  Future<Map<String, dynamic>> getHistory(int sellerId) async {
    try {
      final http.Response response = await http.get(
        Uri.parse(
          '${ApiService.baseUrl}/'
          'seller-balance/'
          '$sellerId/history',
        ),
        headers: await _getHeaders(),
      );

      final Map<String, dynamic> data = _decodeMap(response.body);

      if (response.statusCode == 200) {
        final dynamic rawHistory = data['history'];

        final List<Map<String, dynamic>> history = rawHistory is List
            ? rawHistory
                  .whereType<Map>()
                  .map(
                    (Map<dynamic, dynamic> item) =>
                        Map<String, dynamic>.from(item),
                  )
                  .toList()
            : <Map<String, dynamic>>[];

        return <String, dynamic>{'success': true, 'history': history};
      }

      return <String, dynamic>{
        'success': false,
        'message': data['message']?.toString() ?? 'Riwayat saldo gagal dimuat.',
      };
    } catch (error) {
      return <String, dynamic>{
        'success': false,
        'message':
            'Tidak dapat mengambil '
            'riwayat saldo: $error',
      };
    }
  }

  Future<Map<String, dynamic>> withdraw({
    required int sellerId,
    required double amount,
    required String method,
    required String accountName,
    required String accountNumber,
  }) async {
    try {
      final http.Response response = await http.post(
        Uri.parse(
          '${ApiService.baseUrl}/'
          'seller-balance/'
          '$sellerId/withdraw',
        ),
        headers: await _getHeaders(),
        body: jsonEncode(<String, dynamic>{
          'jumlah': amount,
          'metode': method,
          'nama_rekening': accountName.trim(),
          'nomor_rekening': accountNumber.trim(),
        }),
      );

      final Map<String, dynamic> data = _decodeMap(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return <String, dynamic>{
          'success': true,
          'message': data['message']?.toString() ?? 'Penarikan saldo berhasil.',
          'summary': data['summary'],
        };
      }

      return <String, dynamic>{
        'success': false,
        'message': data['message']?.toString() ?? 'Penarikan saldo gagal.',
      };
    } catch (error) {
      return <String, dynamic>{
        'success': false,
        'message':
            'Tidak dapat menarik saldo: '
            '$error',
      };
    }
  }
}
