import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:komotia/features/auth/presentation/pages/add_product_page.dart';
import 'package:komotia/features/auth/presentation/pages/edit_product_page.dart';
import 'package:komotia/shared/provider/auth_provider.dart';
import 'package:komotia/shared/service/api_service.dart';

class MyProductsPage extends StatefulWidget {
  const MyProductsPage({super.key});

  @override
  State<MyProductsPage> createState() => _MyProductsPageState();
}

class _MyProductsPageState extends State<MyProductsPage> {
  static const Color primaryGreen = Color(0xFF4B5320);
  static const Color backgroundColor = Color(0xFFF9F9F6);
  static const Color lightGreen = Color(0xFFE5F0D3);

  final ApiService _apiService = ApiService();

  List<dynamic> _myProducts = <dynamic>[];

  bool _isLoading = true;

  int? _openingProductId;
  int? _deletingProductId;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchMyProducts();
    });
  }

  int? _parseProductId(dynamic value) {
    if (value is int) {
      return value;
    }

    return int.tryParse(value?.toString() ?? '');
  }

  Future<void> _fetchMyProducts() async {
    final int? userId = context.read<AuthProvider>().userId;

    if (userId == null) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
        _myProducts = <dynamic>[];
      });

      _showMessage(
        'ID penjual tidak ditemukan. Silakan login kembali.',
        isError: true,
      );

      return;
    }

    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final List<dynamic> products = await _apiService.getProductsBySeller(
        userId,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _myProducts = products;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage('Gagal memuat produk: $error', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _formatPrice(dynamic value) {
    final double price = double.tryParse(value?.toString() ?? '0') ?? 0;

    final String text = price.round().toString();
    final StringBuffer result = StringBuffer();

    for (int index = 0; index < text.length; index++) {
      final int remaining = text.length - index;

      result.write(text[index]);

      if (remaining > 1 && remaining % 3 == 1) {
        result.write('.');
      }
    }

    return result.toString();
  }

  Future<void> _openAddProduct() async {
    if (_deletingProductId != null || _openingProductId != null) {
      return;
    }

    final bool? result = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (BuildContext context) {
          return const AddProductPage();
        },
      ),
    );

    if (result == true && mounted) {
      await _fetchMyProducts();
    }
  }

  Future<void> _openEditProduct(Map<String, dynamic> product) async {
    final int? productId = _parseProductId(product['id_product']);

    if (productId == null || productId <= 0) {
      _showMessage('ID produk tidak valid.', isError: true);

      return;
    }

    if (_openingProductId != null || _deletingProductId != null) {
      return;
    }

    setState(() {
      _openingProductId = productId;
    });

    try {
      final bool? result = await Navigator.push<bool>(
        context,
        MaterialPageRoute<bool>(
          builder: (BuildContext context) {
            return EditProductPage(product: product);
          },
        ),
      );

      if (result == true && mounted) {
        await _fetchMyProducts();
      }
    } finally {
      if (mounted) {
        setState(() {
          _openingProductId = null;
        });
      }
    }
  }

  Future<void> _confirmDeleteProduct(Map<String, dynamic> product) async {
    final int? productId = _parseProductId(product['id_product']);

    final String productName = product['nama_product']?.toString() ?? 'Produk';

    if (productId == null || productId <= 0) {
      _showMessage('ID produk tidak valid.', isError: true);

      return;
    }

    if (_openingProductId != null || _deletingProductId != null) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          icon: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.delete_outline,
              color: Colors.red,
              size: 32,
            ),
          ),
          title: const Text('Hapus Produk?', textAlign: TextAlign.center),
          content: Text(
            'Produk "$productName" akan dihapus dari daftar produk. '
            'Tindakan ini tidak dapat dibatalkan.',
            textAlign: TextAlign.center,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              icon: const Icon(
                Icons.delete_outline,
                color: Colors.white,
                size: 18,
              ),
              label: const Text(
                'Hapus',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    await _deleteProduct(productId: productId, productName: productName);
  }

  Future<void> _deleteProduct({
    required int productId,
    required String productName,
  }) async {
    setState(() {
      _deletingProductId = productId;
    });

    try {
      final bool success = await _apiService.deleteBarang(productId);

      if (!mounted) {
        return;
      }

      if (!success) {
        _showMessage(
          'Produk gagal dihapus. Produk mungkin sudah digunakan '
          'dalam transaksi atau masih tersimpan pada data lain.',
          isError: true,
        );

        return;
      }

      setState(() {
        _myProducts.removeWhere((dynamic rawProduct) {
          if (rawProduct is! Map) {
            return false;
          }

          final Map<String, dynamic> product = Map<String, dynamic>.from(
            rawProduct,
          );

          return _parseProductId(product['id_product']) == productId;
        });
      });

      _showMessage('$productName berhasil dihapus.');
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage('Gagal menghapus produk: $error', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _deletingProductId = null;
        });
      }
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).clearSnackBars();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : primaryGreen,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: isError ? 4 : 3),
      ),
    );
  }

  Widget _buildEmptyState() {
    return RefreshIndicator(
      color: primaryGreen,
      onRefresh: _fetchMyProducts,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.65,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 90,
                      height: 90,
                      decoration: const BoxDecoration(
                        color: lightGreen,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.inventory_2_outlined,
                        size: 46,
                        color: primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Belum ada produk',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF4A4A4A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Mulai tambahkan produk pertama Anda.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductList() {
    return RefreshIndicator(
      onRefresh: _fetchMyProducts,
      color: primaryGreen,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
        itemCount: _myProducts.length,
        separatorBuilder: (BuildContext context, int index) {
          return const SizedBox(height: 10);
        },
        itemBuilder: (BuildContext context, int index) {
          final dynamic rawProduct = _myProducts[index];

          final Map<String, dynamic> product = rawProduct is Map
              ? Map<String, dynamic>.from(rawProduct)
              : <String, dynamic>{};

          final int? productId = _parseProductId(product['id_product']);

          final bool isOpening = _openingProductId == productId;

          final bool isDeleting = _deletingProductId == productId;

          final bool isBusy = isOpening || isDeleting;

          final String? imageUrl = ApiService.getFileUrl(
            product['gambar']?.toString() ?? product['gambar_url']?.toString(),
          );

          final String productName =
              product['nama_product']?.toString() ?? 'Tanpa Nama';

          final String unit = product['satuan']?.toString() ?? 'pcs';

          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ListTile(
              onTap: isBusy
                  ? null
                  : () {
                      _openEditProduct(product);
                    },
              contentPadding: const EdgeInsets.all(10),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: imageUrl != null
                    ? Image.network(
                        imageUrl,
                        width: 58,
                        height: 58,
                        fit: BoxFit.cover,
                        loadingBuilder:
                            (
                              BuildContext context,
                              Widget child,
                              ImageChunkEvent? progress,
                            ) {
                              if (progress == null) {
                                return child;
                              }

                              return Container(
                                width: 58,
                                height: 58,
                                color: lightGreen,
                                alignment: Alignment.center,
                                child: const SizedBox(
                                  width: 19,
                                  height: 19,
                                  child: CircularProgressIndicator(
                                    color: primaryGreen,
                                    strokeWidth: 2,
                                  ),
                                ),
                              );
                            },
                        errorBuilder:
                            (
                              BuildContext context,
                              Object error,
                              StackTrace? stackTrace,
                            ) {
                              return _imageFallback();
                            },
                      )
                    : _imageFallback(),
              ),
              title: Text(
                productName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const SizedBox(height: 5),
                  Text(
                    'Rp ${_formatPrice(product['harga'])}',
                    style: const TextStyle(
                      color: primaryGreen,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Stok: ${product['stok'] ?? 0} $unit',
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                  ),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  SizedBox(
                    width: 34,
                    height: 34,
                    child: IconButton(
                      tooltip: 'Edit produk',
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                      onPressed: isBusy
                          ? null
                          : () {
                              _openEditProduct(product);
                            },
                      icon: isOpening
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                color: Colors.blue,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(
                              Icons.edit_outlined,
                              color: Colors.blue,
                              size: 20,
                            ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  SizedBox(
                    width: 34,
                    height: 34,
                    child: IconButton(
                      tooltip: 'Hapus produk',
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                      onPressed: isBusy
                          ? null
                          : () {
                              _confirmDeleteProduct(product);
                            },
                      icon: isDeleting
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                color: Colors.red,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                              size: 21,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _imageFallback() {
    return Container(
      width: 58,
      height: 58,
      color: lightGreen,
      child: const Icon(
        Icons.inventory_2_outlined,
        color: primaryGreen,
        size: 28,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'Produk Saya',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: primaryGreen))
          : _myProducts.isEmpty
          ? _buildEmptyState()
          : _buildProductList(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _deletingProductId != null || _openingProductId != null
            ? null
            : _openAddProduct,
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text(
          'Tambah Produk',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
