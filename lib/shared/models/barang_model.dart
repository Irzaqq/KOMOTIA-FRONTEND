import 'package:komotia/shared/service/api_service.dart';

class BarangModel {
  final int idProduct;
  final String namaProduct;
  final String? deskripsi;
  final int? price;
  final String? category;
  final int? harga;
  final int? stok;
  final String? satuan;
  final String? gambar;
  final int? idUser;
  final int? idCategory;

  BarangModel({
    required this.idProduct,
    required this.namaProduct,
    this.deskripsi,
    this.price,
    this.category,
    this.harga,
    this.stok,
    this.satuan,
    this.gambar,
    this.idUser,
    this.idCategory,
  });

  static int? _parseInt(dynamic value) {
    if (value == null) {
      return null;
    }

    if (value is int) {
      return value;
    }

    if (value is double) {
      return value.toInt();
    }

    if (value is num) {
      return value.toInt();
    }

    return double.tryParse(value.toString())?.toInt();
  }

  static String? _parseProductImage(Map<String, dynamic> json) {
    final String? storedImage = json['gambar']?.toString().trim();

    if (storedImage != null && storedImage.isNotEmpty) {
      final String lowerImage = storedImage.toLowerCase();

      // Produk lama memakai nama gambar dummy.
      // Jangan mengubahnya menjadi URL backend.
      if (lowerImage == 'default.jpg' ||
          lowerImage == 'default.jpeg' ||
          lowerImage == 'default.png' ||
          lowerImage == 'null') {
        return null;
      }

      return ApiService.getFileUrl(storedImage);
    }

    final String? imageUrl = json['gambar_url']?.toString().trim();

    if (imageUrl == null || imageUrl.isEmpty) {
      return null;
    }

    return ApiService.getFileUrl(imageUrl);
  }

  factory BarangModel.fromJson(Map<String, dynamic> json) {
    final int? parsedHarga = _parseInt(json['harga'] ?? json['price']);

    final String? parsedCategory =
        json['category']?.toString() ??
        json['nama_category']?.toString() ??
        json['category_name']?.toString();

    return BarangModel(
      idProduct: _parseInt(json['id_product']) ?? 0,
      namaProduct: json['nama_product']?.toString() ?? 'Tanpa Nama',
      deskripsi: json['deskripsi']?.toString(),
      price: _parseInt(json['price']) ?? parsedHarga,
      category:
          parsedCategory == null ||
              parsedCategory.trim().isEmpty ||
              parsedCategory == 'null'
          ? null
          : parsedCategory,
      harga: parsedHarga,
      stok: _parseInt(json['stok']),
      satuan: json['satuan']?.toString(),
      gambar: _parseProductImage(json),
      idUser: _parseInt(json['id_user']),
      idCategory: _parseInt(json['id_category']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id_product': idProduct,
      'nama_product': namaProduct,
      'deskripsi': deskripsi,
      'price': price,
      'category': category,
      'harga': harga,
      'stok': stok,
      'satuan': satuan,
      'gambar': gambar,
      'id_user': idUser,
      'id_category': idCategory,
    };
  }
}
