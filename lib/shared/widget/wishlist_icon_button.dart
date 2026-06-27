import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:komotia/shared/models/barang_model.dart';
import 'package:komotia/shared/provider/auth_provider.dart';
import 'package:komotia/shared/service/wishlist_service.dart';

class WishlistIconButton extends StatefulWidget {
  final BarangModel product;

  const WishlistIconButton({super.key, required this.product});

  @override
  State<WishlistIconButton> createState() => _WishlistIconButtonState();
}

class _WishlistIconButtonState extends State<WishlistIconButton> {
  static const Color primaryGreen = Color(0xFF4B5320);

  final WishlistService _service = WishlistService();

  bool _isWishlisted = false;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadWishlistStatus();
    });
  }

  Future<void> _loadWishlistStatus() async {
    final AuthProvider auth = context.read<AuthProvider>();

    if (!auth.isLoggedIn || auth.userId == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }

      return;
    }

    final bool result = await _service.isWishlisted(
      userId: auth.userId!,
      productId: widget.product.idProduct,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _isWishlisted = result;
      _isLoading = false;
    });
  }

  Future<void> _toggleWishlist() async {
    if (_isSaving) {
      return;
    }

    final AuthProvider auth = context.read<AuthProvider>();

    if (!auth.isLoggedIn || auth.userId == null) {
      _showMessage('Silakan login untuk menggunakan wishlist.', isError: true);

      return;
    }

    setState(() {
      _isSaving = true;
    });

    final bool previousValue = _isWishlisted;

    setState(() {
      _isWishlisted = !_isWishlisted;
    });

    try {
      final Map<String, dynamic> result = previousValue
          ? await _service.removeWishlist(
              userId: auth.userId!,
              productId: widget.product.idProduct,
            )
          : await _service.addWishlist(
              userId: auth.userId!,
              productId: widget.product.idProduct,
            );

      if (!mounted) {
        return;
      }

      if (result['success'] != true) {
        setState(() {
          _isWishlisted = previousValue;
        });

        _showMessage(
          result['message']?.toString() ?? 'Wishlist gagal diperbarui.',
          isError: true,
        );

        return;
      }

      _showMessage(
        previousValue
            ? 'Produk dihapus dari wishlist.'
            : 'Produk ditambahkan ke wishlist.',
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isWishlisted = previousValue;
      });

      _showMessage('Wishlist gagal diperbarui: $error', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).clearSnackBars();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : primaryGreen,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(14),
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(color: primaryGreen, strokeWidth: 2),
        ),
      );
    }

    return IconButton(
      tooltip: _isWishlisted ? 'Hapus dari wishlist' : 'Tambahkan ke wishlist',
      onPressed: _isSaving ? null : _toggleWishlist,
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: Icon(
          _isWishlisted ? Icons.favorite : Icons.favorite_border,
          key: ValueKey<bool>(_isWishlisted),
          color: _isWishlisted ? Colors.red : const Color(0xFF2D2D2D),
        ),
      ),
    );
  }
}
