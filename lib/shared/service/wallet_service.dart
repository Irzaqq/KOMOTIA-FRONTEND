import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:komotia/shared/service/api_service.dart';

class WalletService {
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
      debugPrint('Respons wallet bukan JSON: $error');
    }

    return <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getWallet(int userId) async {
    try {
      final http.Response response = await http.get(
        Uri.parse(
          '${ApiService.baseUrl}/'
          'wallets/$userId',
        ),
        headers: await _getHeaders(),
      );

      final Map<String, dynamic> data = _decodeMap(response.body);

      if (response.statusCode == 200 && data['wallet'] is Map) {
        return <String, dynamic>{
          'success': true,
          'wallet': Map<String, dynamic>.from(data['wallet'] as Map),
        };
      }

      return <String, dynamic>{
        'success': false,
        'message': data['message']?.toString() ?? 'Saldo gagal dimuat.',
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

  Future<Map<String, dynamic>> getHistory(int userId) async {
    try {
      final http.Response response = await http.get(
        Uri.parse(
          '${ApiService.baseUrl}/'
          'wallets/$userId/history',
        ),
        headers: await _getHeaders(),
      );

      final Map<String, dynamic> data = _decodeMap(response.body);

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

      return <String, dynamic>{
        'success': response.statusCode == 200,
        'history': history,
        'message': data['message']?.toString(),
      };
    } catch (error) {
      return <String, dynamic>{
        'success': false,
        'history': <Map<String, dynamic>>[],
        'message':
            'Riwayat saldo gagal dimuat: '
            '$error',
      };
    }
  }

  Future<Map<String, dynamic>> topUp({
    required int userId,
    required double amount,
    required String method,
  }) async {
    try {
      final http.Response response = await http.post(
        Uri.parse(
          '${ApiService.baseUrl}/'
          'wallets/$userId/topup',
        ),
        headers: await _getHeaders(),
        body: jsonEncode(<String, dynamic>{'jumlah': amount, 'metode': method}),
      );

      final Map<String, dynamic> data = _decodeMap(response.body);

      return <String, dynamic>{
        ...data,
        'success': response.statusCode == 200 || response.statusCode == 201,
      };
    } catch (error) {
      return <String, dynamic>{
        'success': false,
        'message': 'Top up saldo gagal: $error',
      };
    }
  }

  Future<Map<String, dynamic>> payCheckout({
    required int userId,
    required String address,
    required List<Map<String, dynamic>> items,
  }) async {
    try {
      final http.Response response = await http.post(
        Uri.parse(
          '${ApiService.baseUrl}/'
          'wallets/$userId/pay-checkout',
        ),
        headers: await _getHeaders(),
        body: jsonEncode(<String, dynamic>{
          'alamat_pengiriman': address.trim(),
          'items': items,
        }),
      );

      final Map<String, dynamic> data = _decodeMap(response.body);

      debugPrint(
        'Wallet Checkout Status: '
        '${response.statusCode}',
      );

      debugPrint(
        'Wallet Checkout Body: '
        '${response.body}',
      );

      return <String, dynamic>{
        ...data,
        'success': response.statusCode == 200 || response.statusCode == 201,
      };
    } catch (error) {
      return <String, dynamic>{
        'success': false,
        'message':
            'Pembayaran saldo gagal: '
            '$error',
      };
    }
  }
}
