import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:komotia/features/auth/presentation/pages/product_detail_page.dart';
import 'package:komotia/shared/models/barang_model.dart';
import 'package:komotia/shared/provider/auth_provider.dart';
import 'package:komotia/shared/provider/cart_provider.dart';
import 'package:komotia/shared/service/api_service.dart';
import 'package:komotia/shared/service/wishlist_service.dart';

class WishlistPage extends StatefulWidget {
  const WishlistPage({super.key});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  static const Color primaryGreen = Color(0xFF4B5320);

  static const Color lightGreen = Color(0xFFE5F0D3);

  static const Color backgroundColor = Color(0xFFF2F3EC);

  final WishlistService _wishlistService = WishlistService();

  List<BarangModel> _products = <BarangModel>[];

  bool _isLoading = true;
  bool _isClearing = false;

  int? _processingProductId;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadWishlist();
    });
  }

  String _formatRupiah(dynamic value) {
    final int amount;

    if (value is num) {
      amount = value.round();
    } else {
      amount = double.tryParse(value?.toString() ?? '')?.round() ?? 0;
    }

    final String text = amount.toString();

    final StringBuffer result = StringBuffer();

    for (int index = 0; index < text.length; index++) {
      final int remaining = text.length - index;

      result.write(text[index]);

      if (remaining > 1 && remaining % 3 == 1) {
        result.write('.');
      }
    }

    return 'Rp ${result.toString()}';
  }

  Future<void> _loadWishlist({bool showLoading = true}) async {
    final AuthProvider auth = context.read<AuthProvider>();

    if (!auth.isLoggedIn || auth.userId == null) {
      if (!mounted) {
        return;
      }

      setState(() {
        _products = <BarangModel>[];

        _errorMessage = 'Silakan login untuk melihat wishlist.';

        _isLoading = false;
      });

      return;
    }

    if (showLoading && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final List<BarangModel> result = await _wishlistService.getWishlist(
        auth.userId!,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _products = result;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = 'Wishlist gagal dimuat: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _removeProduct(BarangModel product) async {
    if (_processingProductId != null) {
      return;
    }

    final int? userId = context.read<AuthProvider>().userId;

    if (userId == null) {
      _showMessage('ID pengguna tidak ditemukan.', isError: true);

      return;
    }

    setState(() {
      _processingProductId = product.idProduct;
    });

    try {
      final Map<String, dynamic> result = await _wishlistService.removeWishlist(
        userId: userId,
        productId: product.idProduct,
      );

      if (!mounted) {
        return;
      }

      if (result['success'] != true) {
        _showMessage(
          result['message']?.toString() ??
              'Produk gagal dihapus dari wishlist.',
          isError: true,
        );

        return;
      }

      setState(() {
        _products.removeWhere(
          (BarangModel item) => item.idProduct == product.idProduct,
        );
      });

      _showMessage('${product.namaProduct} dihapus dari wishlist.');
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage('Produk gagal dihapus: $error', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _processingProductId = null;
        });
      }
    }
  }

  Future<void> _addToCart(BarangModel product) async {
    if (_processingProductId != null) {
      return;
    }

    final int? userId = context.read<AuthProvider>().userId;

    if (userId == null) {
      _showMessage(
        'ID pengguna tidak ditemukan. Silakan login kembali.',
        isError: true,
      );

      return;
    }

    if ((product.stok ?? 0) <= 0) {
      _showMessage('Stok produk sedang habis.', isError: true);

      return;
    }

    setState(() {
      _processingProductId = product.idProduct;
    });

    try {
      /*
       * Hapus terlebih dahulu dari wishlist database.
       * Produk baru dimasukkan ke keranjang apabila
       * penghapusan wishlist berhasil.
       */
      final Map<String, dynamic> result = await _wishlistService.removeWishlist(
        userId: userId,
        productId: product.idProduct,
      );

      if (!mounted) {
        return;
      }

      if (result['success'] != true) {
        _showMessage(
          result['message']?.toString() ??
              'Produk gagal dihapus dari wishlist.',
          isError: true,
        );

        return;
      }

      context.read<CartProvider>().addItem(product);

      setState(() {
        _products.removeWhere(
          (BarangModel item) => item.idProduct == product.idProduct,
        );
      });

      _showMessage(
        '${product.namaProduct} ditambahkan ke keranjang '
        'dan dihapus dari wishlist.',
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage(
        'Gagal menambahkan produk ke keranjang: $error',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _processingProductId = null;
        });
      }
    }
  }

  Future<void> _clearWishlist() async {
    if (_products.isEmpty || _isClearing) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Kosongkan Wishlist'),
          content: const Text('Semua produk akan dihapus dari wishlist.'),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Hapus Semua',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final int? userId = context.read<AuthProvider>().userId;

    if (userId == null) {
      _showMessage('ID pengguna tidak ditemukan.', isError: true);

      return;
    }

    setState(() {
      _isClearing = true;
    });

    try {
      final Map<String, dynamic> result = await _wishlistService.clearWishlist(
        userId,
      );

      if (!mounted) {
        return;
      }

      if (result['success'] != true) {
        _showMessage(
          result['message']?.toString() ?? 'Wishlist gagal dikosongkan.',
          isError: true,
        );

        return;
      }

      setState(() {
        _products.clear();
      });

      _showMessage('Wishlist berhasil dikosongkan.');
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage('Wishlist gagal dikosongkan: $error', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isClearing = false;
        });
      }
    }
  }

  Future<void> _openDetail(BarangModel product) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return ProductDetailPage(barang: product);
        },
      ),
    );

    if (mounted) {
      await _loadWishlist(showLoading: false);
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
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Widget _buildProductImage(BarangModel product) {
    final String? imageUrl = ApiService.getFileUrl(product.gambar);

    if (imageUrl == null || imageUrl.isEmpty) {
      return Container(
        color: lightGreen,
        child: const Center(
          child: Icon(Icons.eco, color: primaryGreen, size: 48),
        ),
      );
    }

    return Image.network(
      imageUrl,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      loadingBuilder:
          (BuildContext context, Widget child, ImageChunkEvent? progress) {
            if (progress == null) {
              return child;
            }

            return const Center(
              child: CircularProgressIndicator(
                color: primaryGreen,
                strokeWidth: 2,
              ),
            );
          },
      errorBuilder:
          (BuildContext context, Object error, StackTrace? stackTrace) {
            return Container(
              color: lightGreen,
              child: const Center(
                child: Icon(Icons.eco, color: primaryGreen, size: 48),
              ),
            );
          },
    );
  }

  Widget _buildProductCard(BarangModel product) {
    final bool isProcessing = _processingProductId == product.idProduct;

    final bool productAvailable = (product.stok ?? 0) > 0;

    final int productPrice = product.harga ?? product.price ?? 0;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isProcessing
            ? null
            : () {
                _openDetail(product);
              },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  _buildProductImage(product),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      elevation: 3,
                      child: IconButton(
                        tooltip: 'Hapus dari wishlist',
                        onPressed: isProcessing
                            ? null
                            : () {
                                _removeProduct(product);
                              },
                        icon: isProcessing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  color: Colors.red,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.favorite_rounded,
                                color: Colors.red,
                                size: 25,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    product.namaProduct,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2D2D2D),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.deskripsi?.trim().isNotEmpty == true
                        ? product.deskripsi!
                        : 'Produk Komotia',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    _formatRupiah(productPrice),
                    style: const TextStyle(
                      color: primaryGreen,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 36,
                    child: ElevatedButton.icon(
                      onPressed: productAvailable && !isProcessing
                          ? () {
                              _addToCart(product);
                            }
                          : null,
                      icon: isProcessing
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(
                              Icons.add_shopping_cart,
                              size: 15,
                              color: Colors.white,
                            ),
                      label: Text(
                        isProcessing
                            ? 'Memproses...'
                            : productAvailable
                            ? 'Keranjang'
                            : 'Stok Habis',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryGreen,
                        disabledBackgroundColor: Colors.grey,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return RefreshIndicator(
      color: primaryGreen,
      onRefresh: () {
        return _loadWishlist(showLoading: false);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.72,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 84,
                      height: 84,
                      decoration: const BoxDecoration(
                        color: lightGreen,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.favorite_border,
                        color: primaryGreen,
                        size: 43,
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Wishlist Produk',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Tekan ikon hati pada detail produk '
                      'untuk menyimpannya di sini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        height: 1.5,
                      ),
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

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.error_outline, color: Colors.red, size: 58),
            const SizedBox(height: 14),
            Text(
              _errorMessage ?? 'Wishlist gagal dimuat.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () {
                _loadWishlist();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
              style: OutlinedButton.styleFrom(foregroundColor: primaryGreen),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        title: Text(
          _products.isEmpty
              ? 'My Wishlist'
              : 'My Wishlist (${_products.length})',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        actions: <Widget>[
          if (_products.isNotEmpty)
            IconButton(
              tooltip: 'Kosongkan wishlist',
              onPressed: _isClearing || _processingProductId != null
                  ? null
                  : _clearWishlist,
              icon: _isClearing
                  ? const SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: primaryGreen))
          : _errorMessage != null
          ? _buildErrorState()
          : _products.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
              color: primaryGreen,
              onRefresh: () {
                return _loadWishlist(showLoading: false);
              },
              child: GridView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                itemCount: _products.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.61,
                ),
                itemBuilder: (BuildContext context, int index) {
                  return _buildProductCard(_products[index]);
                },
              ),
            ),
    );
  }
}
