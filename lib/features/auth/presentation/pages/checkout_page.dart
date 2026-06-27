import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:komotia/features/auth/presentation/pages/payment_success_page.dart';
import 'package:komotia/shared/provider/auth_provider.dart';
import 'package:komotia/shared/provider/cart_provider.dart';
import 'package:komotia/shared/service/api_service.dart';
import 'package:komotia/shared/service/wallet_service.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  static const Color primaryGreen = Color(0xFF4B5320);

  static const Color bgColor = Color(0xFFF9F9F6);

  final TextEditingController _addressController = TextEditingController();

  final TextEditingController _noteController = TextEditingController();

  final WalletService _walletService = WalletService();

  String _selectedPayment = 'saldo';

  XFile? _paymentProof;

  double _walletBalance = 0;

  bool _isProcessing = false;
  bool _isLoadingWallet = true;

  final List<Map<String, dynamic>> _paymentMethods = <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 'saldo',
      'label': 'Saldo Komotia',
      'icon': Icons.account_balance_wallet,
    },
    <String, dynamic>{
      'id': 'bca',
      'label': 'BCA',
      'image': 'assets/images/BCA.png',
    },
    <String, dynamic>{
      'id': 'bri',
      'label': 'BRI',
      'image': 'assets/images/BRI.png',
    },
    <String, dynamic>{
      'id': 'mandiri',
      'label': 'Mandiri',
      'image': 'assets/images/Mandiri.png',
    },
    <String, dynamic>{
      'id': 'gopay',
      'label': 'GoPay',
      'image': 'assets/images/GOPAY.png',
    },
    <String, dynamic>{
      'id': 'dana',
      'label': 'DANA',
      'image': 'assets/images/DANA.png',
    },
    <String, dynamic>{
      'id': 'spay',
      'label': 'ShopeePay',
      'image': 'assets/images/SPAY.png',
    },
    <String, dynamic>{
      'id': 'qris',
      'label': 'QRIS',
      'image': 'assets/images/QRIS.png',
    },
    <String, dynamic>{
      'id': 'cod',
      'label': 'COD (Bayar di Tempat)',
      'image': 'assets/images/GOSEND.png',
    },
  ];

  bool get _requiresPaymentProof {
    return _selectedPayment != 'cod' && _selectedPayment != 'saldo';
  }

  bool get _usingWallet {
    return _selectedPayment == 'saldo';
  }

  bool get _usingCod {
    return _selectedPayment == 'cod';
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadWallet();
    });
  }

  @override
  void dispose() {
    _addressController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatRupiah(dynamic value) {
    final int amount = _toDouble(value).round();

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

  Future<void> _loadWallet() async {
    final int? userId = context.read<AuthProvider>().userId;

    if (userId == null) {
      if (mounted) {
        setState(() {
          _walletBalance = 0;
          _isLoadingWallet = false;
        });
      }

      return;
    }

    final Map<String, dynamic> result = await _walletService.getWallet(userId);

    if (!mounted) {
      return;
    }

    final dynamic rawWallet = result['wallet'];

    final Map<String, dynamic> wallet = rawWallet is Map
        ? Map<String, dynamic>.from(rawWallet)
        : <String, dynamic>{};

    setState(() {
      _walletBalance = _toDouble(wallet['saldo']);

      _isLoadingWallet = false;
    });
  }

  Future<void> _showPaymentProofOptions() async {
    if (_isProcessing) {
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: primaryGreen,
                ),
                title: const Text('Ambil dari Kamera'),
                onTap: () {
                  Navigator.pop(sheetContext);

                  _pickPaymentProof(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: primaryGreen,
                ),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.pop(sheetContext);

                  _pickPaymentProof(ImageSource.gallery);
                },
              ),
              const SizedBox(height: 14),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickPaymentProof(ImageSource source) async {
    final XFile? selectedFile = await ImagePicker().pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
      maxHeight: 1600,
    );

    if (selectedFile != null && mounted) {
      setState(() {
        _paymentProof = selectedFile;
      });
    }
  }

  Future<void> _processCheckout() async {
    final CartProvider cart = context.read<CartProvider>();

    final AuthProvider auth = context.read<AuthProvider>();

    if (cart.items.isEmpty || _isProcessing) {
      return;
    }

    if (auth.userId == null) {
      _showMessage('Silakan login terlebih dahulu.', isError: true);

      return;
    }

    final String address = _addressController.text.trim();

    final String note = _noteController.text.trim();

    if (address.isEmpty) {
      _showMessage('Alamat pengiriman wajib diisi.', isError: true);

      return;
    }

    final double subtotal = cart.totalAmount.toDouble();

    const double shippingCost = 25000;

    final double tax = (subtotal * 0.11).roundToDouble();

    final double total = subtotal + shippingCost + tax;

    if (_usingWallet && _walletBalance < total) {
      _showMessage(
        'Saldo Komotia tidak mencukupi. '
        'Kekurangan '
        '${_formatRupiah(total - _walletBalance)}.',
        isError: true,
      );

      return;
    }

    if (_requiresPaymentProof && _paymentProof == null) {
      _showMessage('Upload bukti pembayaran terlebih dahulu.', isError: true);

      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      int? transactionId;
      double paidTotal = total;

      if (_usingWallet) {
        final List<Map<String, dynamic>> checkoutItems = cart.items.values.map((
          item,
        ) {
          return <String, dynamic>{
            'id_product': item.product.idProduct,
            'jumlah': item.quantity,
          };
        }).toList();

        final Map<String, dynamic> result = await _walletService.payCheckout(
          userId: auth.userId!,
          address: address,
          items: checkoutItems,
        );

        if (result['success'] != true) {
          throw Exception(
            result['message']?.toString() ?? 'Pembayaran saldo gagal.',
          );
        }

        transactionId = result['id_transaction'] is int
            ? result['id_transaction'] as int
            : int.tryParse(result['id_transaction']?.toString() ?? '');

        paidTotal = _toDouble(result['total_bayar']);

        if (paidTotal <= 0) {
          paidTotal = total;
        }

        if (mounted) {
          setState(() {
            _walletBalance = _toDouble(result['saldo_tersisa']);
          });
        }
      } else {
        final ApiService apiService = ApiService();

        transactionId = await apiService.createTransaction(
          idUser: auth.userId!,
          totalHarga: total,
          alamatPengiriman: address,
          metodePembayaran: _selectedPayment,
          catatan: note.isEmpty ? null : note,
        );

        if (transactionId == null) {
          throw Exception('Gagal membuat transaksi.');
        }

        for (final item in cart.items.values) {
          final double unitPrice = (item.product.harga ?? 0).toDouble();

          final bool detailSuccess = await apiService.createTransactionDetail(
            idTransaction: transactionId,
            idProduct: item.product.idProduct,
            jumlah: item.quantity,
            hargaSatuan: unitPrice,
            subtotal: unitPrice * item.quantity,
          );

          if (!detailSuccess) {
            throw Exception('Gagal menyimpan detail produk.');
          }
        }

        /*
         * COD tidak membuat pembayaran pada saat checkout.
         * Pembayaran dilakukan ketika barang diterima pembeli.
         *
         * Transfer bank dan e-wallet tetap membuat data pembayaran.
         */
        if (!_usingCod) {
          final int? paymentId = await apiService.createPayment(
            idTransaction: transactionId,
            jumlahBayar: total,
            buktiTransfer: _paymentProof,
          );

          if (paymentId == null) {
            throw Exception('Gagal membuat pembayaran.');
          }
        }
      }

      if (transactionId == null) {
        throw Exception('ID transaksi tidak ditemukan.');
      }

      cart.clearCart();

      if (!mounted) {
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(
          builder: (BuildContext context) {
            return PaymentSuccessPage(
              idTransaction: transactionId!,
              totalBayar: paidTotal,
              metodePembayaran: _selectedPayment,
            );
          },
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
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
      ),
    );
  }

  Widget _buildPaymentIcon(Map<String, dynamic> method) {
    if (method['icon'] is IconData) {
      return Icon(method['icon'] as IconData, color: primaryGreen, size: 25);
    }

    return Image.asset(
      method['image'].toString(),
      width: 36,
      height: 36,
      fit: BoxFit.contain,
      errorBuilder:
          (BuildContext context, Object error, StackTrace? stackTrace) {
            return const Icon(
              Icons.payment_outlined,
              color: primaryGreen,
              size: 25,
            );
          },
    );
  }

  Widget _buildPaymentMethods(double total) {
    return Column(
      children: _paymentMethods.map((Map<String, dynamic> method) {
        final String methodId = method['id'].toString();

        final bool selected = _selectedPayment == methodId;

        final bool isWallet = methodId == 'saldo';

        final bool insufficient = isWallet && _walletBalance < total;

        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedPayment = methodId;

              if (methodId == 'cod' || methodId == 'saldo') {
                _paymentProof = null;
              }
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: const EdgeInsets.only(bottom: 9),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected
                  ? primaryGreen.withValues(alpha: 0.08)
                  : const Color(0xFFF4F5F0),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? primaryGreen : Colors.transparent,
                width: 1.5,
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: _buildPaymentIcon(method),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        method['label'].toString(),
                        style: TextStyle(
                          fontWeight: selected
                              ? FontWeight.bold
                              : FontWeight.w600,
                          color: insufficient ? Colors.red : Colors.black87,
                        ),
                      ),
                      if (isWallet)
                        Text(
                          _isLoadingWallet
                              ? 'Memuat saldo...'
                              : 'Saldo: '
                                    '${_formatRupiah(_walletBalance)}',
                          style: TextStyle(
                            fontSize: 11,
                            color: insufficient
                                ? Colors.red
                                : Colors.grey.shade600,
                          ),
                        ),
                      if (methodId == 'cod')
                        Text(
                          'Bayar saat barang diterima',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                    ],
                  ),
                ),
                if (selected)
                  const Icon(Icons.check_circle, color: primaryGreen),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF4F5F0),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryGreen, width: 1.5),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, color: primaryGreen),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _priceRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(label, style: TextStyle(color: Colors.grey.shade600)),
          Text(
            _formatRupiah(value),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  String _checkoutButtonText(double total) {
    if (_isProcessing) {
      return _usingCod ? 'Membuat Pesanan...' : 'Memproses Pembayaran...';
    }

    if (_usingWallet) {
      return 'Bayar dengan Saldo • '
          '${_formatRupiah(total)}';
    }

    if (_usingCod) {
      return 'Buat Pesanan COD • '
          '${_formatRupiah(total)}';
    }

    return 'Bayar Sekarang • '
        '${_formatRupiah(total)}';
  }

  IconData _checkoutButtonIcon() {
    if (_usingWallet) {
      return Icons.account_balance_wallet;
    }

    if (_usingCod) {
      return Icons.local_shipping_outlined;
    }

    return Icons.lock_outline;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        title: const Text(
          'Checkout',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Consumer<CartProvider>(
        builder: (BuildContext context, CartProvider cart, Widget? child) {
          if (cart.items.isEmpty) {
            return const Center(child: Text('Keranjang kosong'));
          }

          final double subtotal = cart.totalAmount.toDouble();

          const double shippingCost = 25000;

          final double tax = (subtotal * 0.11).roundToDouble();

          final double total = subtotal + shippingCost + tax;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _buildSectionCard(
                  title: 'Ringkasan Pesanan',
                  icon: Icons.shopping_bag_outlined,
                  child: Column(
                    children: <Widget>[
                      ...cart.items.values.map((item) {
                        final double itemTotal =
                            (item.product.harga ?? 0).toDouble() *
                            item.quantity;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: <Widget>[
                              const Icon(
                                Icons.inventory_2_outlined,
                                color: primaryGreen,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${item.product.namaProduct} '
                                  '× ${item.quantity}',
                                ),
                              ),
                              Text(
                                _formatRupiah(itemTotal),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      const Divider(),
                      _priceRow('Subtotal', subtotal),
                      _priceRow('Pengiriman', shippingCost),
                      _priceRow('Pajak (11%)', tax),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          const Text(
                            'Total',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _formatRupiah(total),
                            style: const TextStyle(
                              fontSize: 19,
                              color: primaryGreen,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _buildSectionCard(
                  title: 'Alamat Pengiriman',
                  icon: Icons.location_on_outlined,
                  child: TextField(
                    controller: _addressController,
                    maxLines: 3,
                    textInputAction: TextInputAction.newline,
                    decoration: _inputDecoration('Masukkan alamat lengkap'),
                  ),
                ),
                const SizedBox(height: 16),
                _buildSectionCard(
                  title: 'Catatan (Opsional)',
                  icon: Icons.note_alt_outlined,
                  child: TextField(
                    controller: _noteController,
                    maxLines: 2,
                    textInputAction: TextInputAction.newline,
                    decoration: _inputDecoration('Contoh: packing rapi'),
                  ),
                ),
                const SizedBox(height: 16),
                _buildSectionCard(
                  title: 'Metode Pembayaran',
                  icon: Icons.payment_outlined,
                  child: _buildPaymentMethods(total),
                ),
                if (_requiresPaymentProof) ...<Widget>[
                  const SizedBox(height: 16),
                  _buildSectionCard(
                    title: 'Bukti Pembayaran',
                    icon: Icons.upload_file_outlined,
                    child: _paymentProof == null
                        ? SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _showPaymentProofOptions,
                              icon: const Icon(
                                Icons.add_photo_alternate_outlined,
                              ),
                              label: const Text('Pilih Bukti Pembayaran'),
                            ),
                          )
                        : ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.check_circle,
                              color: primaryGreen,
                            ),
                            title: const Text('Bukti pembayaran dipilih'),
                            subtitle: Text(
                              _paymentProof!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: IconButton(
                              onPressed: () {
                                setState(() {
                                  _paymentProof = null;
                                });
                              },
                              icon: const Icon(Icons.close, color: Colors.red),
                            ),
                          ),
                  ),
                ],
                if (_usingCod) ...<Widget>[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF4E5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: primaryGreen.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.local_shipping_outlined,
                          color: primaryGreen,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Pesanan COD tidak memerlukan bukti pembayaran. '
                            'Pembayaran dilakukan saat pesanan diterima.',
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.4,
                              color: primaryGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: _isProcessing ? null : _processCheckout,
                    icon: _isProcessing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Icon(_checkoutButtonIcon(), color: Colors.white),
                    label: Text(
                      _checkoutButtonText(total),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryGreen,
                      disabledBackgroundColor: Colors.grey,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}
