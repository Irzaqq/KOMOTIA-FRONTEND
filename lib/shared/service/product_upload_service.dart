import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:komotia/shared/service/api_service.dart';

class ProductUploadService {
  Map<String, dynamic> _decodeResponse(String body) {
    if (body.trim().isEmpty) {
      return <String, dynamic>{};
    }

    try {
      final dynamic decoded = jsonDecode(body);

      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (error) {
      debugPrint('Respons produk bukan JSON: $error');
    }

    return <String, dynamic>{};
  }

  MediaType _getImageMediaType(String fileName) {
    final String lowerName = fileName.toLowerCase();

    if (lowerName.endsWith('.png')) {
      return MediaType('image', 'png');
    }

    if (lowerName.endsWith('.webp')) {
      return MediaType('image', 'webp');
    }

    return MediaType('image', 'jpeg');
  }

  Future<Map<String, String>> _getHeaders() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();

    final String? token = preferences.getString('token');

    return <String, String>{
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<void> _attachImage({
    required http.MultipartRequest request,
    required XFile image,
  }) async {
    final List<int> imageBytes = await image.readAsBytes();

    request.files.add(
      http.MultipartFile.fromBytes(
        'gambar',
        imageBytes,
        filename: image.name,
        contentType: _getImageMediaType(image.name),
      ),
    );
  }

  Future<Map<String, dynamic>> addProductWithImage({
    required String productName,
    required String description,
    required int price,
    required int stock,
    required String unit,
    required int userId,
    required int categoryId,
    required String categoryName,
    required XFile image,
  }) async {
    try {
      final Uri endpoint = Uri.parse('${ApiService.baseUrl}/products');

      final http.MultipartRequest request = http.MultipartRequest(
        'POST',
        endpoint,
      );

      request.headers.addAll(await _getHeaders());

      request.fields.addAll(<String, String>{
        'nama_product': productName.trim(),
        'deskripsi': description.trim(),
        'harga': price.toString(),
        'price': price.toString(),
        'stok': stock.toString(),
        'satuan': unit.trim(),
        'id_user': userId.toString(),
        'id_category': categoryId.toString(),
        'category': categoryName.trim(),
      });

      await _attachImage(request: request, image: image);

      debugPrint('Tambah produk URL: $endpoint');

      debugPrint(
        'Tambah produk fields: '
        '${request.fields}',
      );

      final http.StreamedResponse streamedResponse = await request.send();

      final http.Response response = await http.Response.fromStream(
        streamedResponse,
      );

      debugPrint(
        'Tambah Produk Status: '
        '${response.statusCode}',
      );

      debugPrint(
        'Tambah Produk Body: '
        '${response.body}',
      );

      final Map<String, dynamic> responseData = _decodeResponse(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return <String, dynamic>{
          ...responseData,
          'success': true,
          'message':
              responseData['message']?.toString() ??
              'Produk berhasil ditambahkan.',
        };
      }

      return <String, dynamic>{
        ...responseData,
        'success': false,
        'message':
            responseData['message']?.toString() ??
            responseData['error']?.toString() ??
            'Produk gagal ditambahkan. '
                'Status ${response.statusCode}.',
      };
    } catch (error, stackTrace) {
      debugPrint('Error Tambah Produk: $error');

      debugPrint(
        'Stack Tambah Produk: '
        '$stackTrace',
      );

      return <String, dynamic>{
        'success': false,
        'message':
            'Tidak dapat terhubung ke server: '
            '$error',
      };
    }
  }

  Future<Map<String, dynamic>> updateProductWithImage({
    required int productId,
    required String productName,
    required String description,
    required int price,
    required int stock,
    required String unit,
    required int userId,
    required int categoryId,
    required String categoryName,
    XFile? image,
  }) async {
    try {
      final Uri endpoint = Uri.parse(
        '${ApiService.baseUrl}/'
        'products/$productId',
      );

      final http.MultipartRequest request = http.MultipartRequest(
        'PUT',
        endpoint,
      );

      request.headers.addAll(await _getHeaders());

      request.fields.addAll(<String, String>{
        'nama_product': productName.trim(),
        'deskripsi': description.trim(),
        'harga': price.toString(),
        'price': price.toString(),
        'stok': stock.toString(),
        'satuan': unit.trim(),
        'id_user': userId.toString(),
        'id_category': categoryId.toString(),
        'category': categoryName.trim(),
      });

      if (image != null) {
        await _attachImage(request: request, image: image);
      }

      debugPrint('Edit produk URL: $endpoint');

      debugPrint(
        'Edit produk fields: '
        '${request.fields}',
      );

      debugPrint(
        'Foto baru: '
        '${image?.name ?? 'tidak diganti'}',
      );

      final http.StreamedResponse streamedResponse = await request.send();

      final http.Response response = await http.Response.fromStream(
        streamedResponse,
      );

      debugPrint(
        'Edit Produk Status: '
        '${response.statusCode}',
      );

      debugPrint(
        'Edit Produk Body: '
        '${response.body}',
      );

      final Map<String, dynamic> responseData = _decodeResponse(response.body);

      if (response.statusCode == 200) {
        return <String, dynamic>{
          ...responseData,
          'success': true,
          'message':
              responseData['message']?.toString() ??
              'Produk berhasil diperbarui.',
        };
      }

      return <String, dynamic>{
        ...responseData,
        'success': false,
        'message':
            responseData['message']?.toString() ??
            responseData['error']?.toString() ??
            'Produk gagal diperbarui. '
                'Status ${response.statusCode}.',
      };
    } catch (error, stackTrace) {
      debugPrint('Error Edit Produk: $error');

      debugPrint(
        'Stack Edit Produk: '
        '$stackTrace',
      );

      return <String, dynamic>{
        'success': false,
        'message':
            'Tidak dapat terhubung ke server: '
            '$error',
      };
    }
  }
}
