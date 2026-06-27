import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:komotia/features/auth/presentation/pages/checkout_page.dart';
import 'package:komotia/shared/models/barang_model.dart';
import 'package:komotia/shared/provider/cart_provider.dart';
import 'package:komotia/shared/service/api_service.dart';
import 'package:komotia/shared/widget/wishlist_icon_button.dart';

class ProductDetailPage extends StatefulWidget {
  final BarangModel barang;

  const ProductDetailPage({super.key, required this.barang});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  static const Color primaryGreen = Color(0xFF4B5320);
  static const Color lightGreen = Color(0xFFE5F0D3);
  static const Color backgroundColor = Color(0xFFF2F3EC);

  int _quantity = 1;

  int get _productPrice {
    return widget.barang.harga ?? widget.barang.price ?? 0;
  }

  int get _productStock {
    return widget.barang.stok ?? 0;
  }

  String get _productUnit {
    final String? unit = widget.barang.satuan?.trim();

    if (unit == null || unit.isEmpty) {
      return 'pcs';
    }

    return unit;
  }

  String? get _productImageUrl {
    return ApiService.getFileUrl(widget.barang.gambar);
  }

  String get _price {
    return 'Rp ${_formatNumber(_productPrice)}';
  }

  String get _totalPrice {
    final int total = _productPrice * _quantity;

    return 'Rp ${_formatNumber(total)}';
  }

  String _formatNumber(int number) {
    final String text = number.toString();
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

  void _incrementQuantity() {
    if (_productStock <= 0) {
      return;
    }

    if (_quantity >= _productStock) {
      _showMessage('Jumlah tidak boleh melebihi stok produk.', isError: true);

      return;
    }

    setState(() {
      _quantity++;
    });
  }

  void _decrementQuantity() {
    if (_quantity <= 1) {
      return;
    }

    setState(() {
      _quantity--;
    });
  }

  void _addSelectedQuantityToCart({bool showMessage = true}) {
    if (_productStock <= 0) {
      _showMessage('Stok produk sedang habis.', isError: true);

      return;
    }

    final CartProvider cart = context.read<CartProvider>();

    for (int index = 0; index < _quantity; index++) {
      cart.addItem(widget.barang);
    }

    if (showMessage) {
      _showMessage(
        '$_quantity × ${widget.barang.namaProduct} '
        'ditambahkan ke keranjang.',
      );
    }
  }

  void _addToCart() {
    _addSelectedQuantityToCart();
  }

  Future<void> _buyNow() async {
    if (_productStock <= 0) {
      _showMessage('Stok produk sedang habis.', isError: true);

      return;
    }

    _addSelectedQuantityToCart(showMessage: false);

    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const CheckoutPage();
        },
      ),
    );
  }

  void _shareProduct() {
    _showMessage('Fitur bagikan segera hadir.');
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).clearSnackBars();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? Colors.red : primaryGreen,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final BarangModel barang = widget.barang;

    final String category = barang.category?.trim().isNotEmpty == true
        ? barang.category!.trim().toUpperCase()
        : 'UMUM';

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2D2D2D)),
        ),
        title: const Text(
          'Detail Produk',
          style: TextStyle(
            color: Color(0xFF2D2D2D),
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        actions: <Widget>[
          WishlistIconButton(product: barang),
          IconButton(
            tooltip: 'Bagikan produk',
            onPressed: _shareProduct,
            icon: const Icon(Icons.share_outlined, color: Color(0xFF2D2D2D)),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _buildProductImage(),
                  _buildMainProductInformation(
                    barang: barang,
                    category: category,
                  ),
                  const SizedBox(height: 8),
                  _buildDescriptionSection(barang),
                  const SizedBox(height: 8),
                  _buildShippingSection(),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          _buildBottomActionBar(),
        ],
      ),
    );
  }

  Widget _buildProductImage() {
    final String? imageUrl = _productImageUrl;

    if (imageUrl == null || imageUrl.isEmpty) {
      return _buildImageFallback();
    }

    return SizedBox(
      width: double.infinity,
      height: 280,
      child: Image.network(
        imageUrl,
        width: double.infinity,
        height: 280,
        fit: BoxFit.cover,
        loadingBuilder:
            (
              BuildContext context,
              Widget child,
              ImageChunkEvent? loadingProgress,
            ) {
              if (loadingProgress == null) {
                return child;
              }

              final int? totalBytes = loadingProgress.expectedTotalBytes;

              return Container(
                color: Colors.grey.shade100,
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    CircularProgressIndicator(
                      color: primaryGreen,
                      strokeWidth: 2,
                      value: totalBytes == null
                          ? null
                          : loadingProgress.cumulativeBytesLoaded / totalBytes,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Memuat gambar...',
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              );
            },
        errorBuilder:
            (BuildContext context, Object error, StackTrace? stackTrace) {
              return _buildImageFallback();
            },
      ),
    );
  }

  Widget _buildImageFallback() {
    return Container(
      width: double.infinity,
      height: 280,
      color: lightGreen.withValues(alpha: 0.5),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(Icons.eco, size: 64, color: primaryGreen.withValues(alpha: 0.4)),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              widget.barang.namaProduct,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: primaryGreen.withValues(alpha: 0.65),
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainProductInformation({
    required BarangModel barang,
    required String category,
  }) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: lightGreen,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              category,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: primaryGreen,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            barang.namaProduct,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFF2D2D2D),
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _price,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: primaryGreen,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: <Widget>[
              _buildBadge(
                color: Colors.amber.shade50,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.star_rounded,
                      color: Colors.amber,
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      '4.8',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D2D2D),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '(128 ulasan)',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              _buildBadge(
                color: _productStock > 0 ? lightGreen : Colors.red.shade50,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      _productStock > 0
                          ? Icons.inventory_2_outlined
                          : Icons.remove_shopping_cart,
                      size: 16,
                      color: _productStock > 0 ? primaryGreen : Colors.red,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _productStock > 0
                          ? 'Stok: $_productStock $_productUnit'
                          : 'Stok Habis',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _productStock > 0 ? primaryGreen : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionSection(BarangModel barang) {
    final String description = barang.deskripsi?.trim().isNotEmpty == true
        ? barang.deskripsi!.trim()
        : 'Produk pertanian berkualitas dari Komotia. '
              'Produk telah dipilih agar sesuai dengan '
              'kebutuhan pertanian Anda.';

    return _buildSection(
      icon: Icons.description_outlined,
      title: 'Deskripsi Produk',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          description,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade700,
            height: 1.6,
          ),
        ),
      ),
    );
  }

  Widget _buildShippingSection() {
    return _buildSection(
      icon: Icons.local_shipping_outlined,
      title: 'Informasi Pengiriman',
      child: Column(
        children: <Widget>[
          _buildInfoRow(
            Icons.local_shipping_outlined,
            'Biaya Pengiriman',
            'Dihitung pada halaman checkout',
          ),
          _buildDivider(),
          _buildInfoRow(
            Icons.access_time_outlined,
            'Estimasi Tiba',
            '2–4 hari kerja',
          ),
          _buildDivider(),
          _buildInfoRow(
            Icons.verified_user_outlined,
            'Jaminan Produk',
            'Produk sesuai deskripsi penjual',
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActionBar() {
    final bool productAvailable = _productStock > 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: <Widget>[
            Container(
              height: 46,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _buildQuantityButton(
                    icon: Icons.remove,
                    onPressed: _quantity > 1 ? _decrementQuantity : null,
                  ),
                  Container(
                    constraints: const BoxConstraints(minWidth: 34),
                    alignment: Alignment.center,
                    child: Text(
                      '$_quantity',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  _buildQuantityButton(
                    icon: Icons.add,
                    onPressed: productAvailable && _quantity < _productStock
                        ? _incrementQuantity
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 46,
                child: OutlinedButton.icon(
                  onPressed: productAvailable ? _addToCart : null,
                  icon: const Icon(Icons.add_shopping_cart, size: 17),
                  label: Text(
                    _totalPrice,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryGreen,
                    side: const BorderSide(color: primaryGreen, width: 1.5),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: productAvailable ? _buyNow : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryGreen,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade400,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    productAvailable ? 'Beli Sekarang' : 'Stok Habis',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadge({required Color color, required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: child,
    );
  }

  Widget _buildSection({
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 20, color: primaryGreen),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildQuantityButton({
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(
          icon,
          size: 18,
          color: onPressed == null ? Colors.grey.shade400 : primaryGreen,
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 10),
      child: Divider(height: 1),
    );
  }

  Widget _buildInfoRow(IconData icon, String title, String subtitle) {
    return Row(
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: lightGreen,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 20, color: primaryGreen),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2D2D2D),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
