import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:komotia/shared/provider/auth_provider.dart';
import 'package:komotia/shared/service/api_service.dart';

class SellerOrdersPage extends StatefulWidget {
  const SellerOrdersPage({super.key});

  @override
  State<SellerOrdersPage> createState() => _SellerOrdersPageState();
}

class _SellerOrdersPageState extends State<SellerOrdersPage> {
  static const Color primaryGreen = Color(0xFF4B5320);
  static const Color lightGreen = Color(0xFFE5F0D3);
  static const Color backgroundColor = Color(0xFFF2F3EC);

  final ApiService _apiService = ApiService();

  List<Map<String, dynamic>> _orders = <Map<String, dynamic>>[];

  bool _isLoading = true;
  String? _errorMessage;
  int? _busyTransactionId;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadOrders();
    });
  }

  int? _parseInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value?.toString() ?? '');
  }

  double _parseDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _normalizeText(dynamic value) {
    return value?.toString().trim().toLowerCase() ?? '';
  }

  String _formatRupiah(dynamic value) {
    final int amount = _parseDouble(value).round();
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

  Map<String, dynamic>? _getPayment(Map<String, dynamic> order) {
    final dynamic rawPayment = order['payment'];

    if (rawPayment is Map) {
      return Map<String, dynamic>.from(rawPayment);
    }

    return null;
  }

  String _getPaymentStatus(Map<String, dynamic> order) {
    final String paymentMethod = _normalizeText(order['metode_pembayaran']);

    if (paymentMethod == 'cod') {
      return 'cod';
    }

    final Map<String, dynamic>? payment = _getPayment(order);

    return _normalizeText(payment?['status_verifikasi']);
  }

  String _getTransactionStatus(Map<String, dynamic> order) {
    final String status = _normalizeText(order['status']);

    return status.isEmpty ? 'pending' : status;
  }

  String _transactionStatusLabel(String status) {
    switch (status) {
      case 'dibayar':
        return 'Sudah Dibayar';

      case 'diproses':
        return 'Diproses';

      case 'dikirim':
        return 'Dikirim';

      case 'selesai':
        return 'Selesai';

      case 'dibatalkan':
        return 'Dibatalkan';

      default:
        return 'Pesanan Baru';
    }
  }

  Color _transactionStatusColor(String status) {
    switch (status) {
      case 'dibayar':
        return Colors.blue;

      case 'diproses':
        return Colors.orange;

      case 'dikirim':
        return Colors.indigo;

      case 'selesai':
        return Colors.green;

      case 'dibatalkan':
        return Colors.red;

      default:
        return primaryGreen;
    }
  }

  String _paymentStatusLabel(String status) {
    switch (status) {
      case 'diterima':
        return 'Pembayaran Diterima';

      case 'ditolak':
        return 'Pembayaran Ditolak';

      case 'cod':
        return 'Bayar di Tempat';

      case 'menunggu':
        return 'Menunggu Verifikasi';

      default:
        return 'Data Pembayaran Belum Tersedia';
    }
  }

  Color _paymentStatusColor(String status) {
    switch (status) {
      case 'diterima':
        return Colors.green;

      case 'ditolak':
        return Colors.red;

      case 'cod':
        return Colors.blueGrey;

      case 'menunggu':
        return Colors.orange;

      default:
        return Colors.grey;
    }
  }

  List<Map<String, dynamic>> _filterOrders(Set<String> statuses) {
    return _orders.where((Map<String, dynamic> order) {
      return statuses.contains(_getTransactionStatus(order));
    }).toList();
  }

  Future<void> _loadOrders({bool showLoading = true}) async {
    final int? sellerId = context.read<AuthProvider>().userId;

    if (sellerId == null) {
      if (mounted) {
        setState(() {
          _orders = <Map<String, dynamic>>[];
          _isLoading = false;
          _errorMessage = 'ID penjual tidak ditemukan. Silakan login kembali.';
        });
      }

      return;
    }

    if (showLoading && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final List<Map<String, dynamic>> sellerOrders = await _apiService
          .getSellerOrders(sellerId);

      final List<Map<String, dynamic>> ordersWithPayment = await Future.wait(
        sellerOrders.map((Map<String, dynamic> order) async {
          final int? transactionId = _parseInt(order['id_transaction']);

          if (transactionId == null) {
            return <String, dynamic>{...order, 'payment': null};
          }

          final Map<String, dynamic>? rawPayment = await _apiService
              .getPaymentByTransaction(transactionId);

          Map<String, dynamic>? payment;

          if (rawPayment != null) {
            final dynamic nestedPayment = rawPayment['payment'];

            if (nestedPayment is Map) {
              payment = Map<String, dynamic>.from(nestedPayment);
            } else {
              payment = rawPayment;
            }
          }

          return <String, dynamic>{...order, 'payment': payment};
        }),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _orders = ordersWithPayment;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = 'Gagal mengambil pesanan: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<bool> _showVerificationDialog({required bool accept}) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(accept ? 'Terima Pembayaran' : 'Tolak Pembayaran'),
          content: Text(
            accept
                ? 'Pastikan nominal dan bukti pembayaran sudah sesuai.'
                : 'Pembayaran akan ditandai ditolak. Lanjutkan?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: accept ? Colors.green : Colors.red,
                foregroundColor: Colors.white,
              ),
              child: Text(accept ? 'Terima' : 'Tolak'),
            ),
          ],
        );
      },
    );

    return confirmed == true;
  }

  Future<void> _verifyPayment({
    required Map<String, dynamic> order,
    required bool accept,
  }) async {
    final int? transactionId = _parseInt(order['id_transaction']);

    final Map<String, dynamic>? payment = _getPayment(order);

    final int? paymentId = _parseInt(payment?['id_payment']);

    if (transactionId == null || paymentId == null) {
      _showMessage('Data pembayaran tidak lengkap.', isError: true);

      return;
    }

    final bool confirmed = await _showVerificationDialog(accept: accept);

    if (!confirmed || !mounted) {
      return;
    }

    setState(() {
      _busyTransactionId = transactionId;
    });

    try {
      final String newPaymentStatus = accept ? 'diterima' : 'ditolak';

      final bool paymentSuccess = await _apiService.updatePaymentStatus(
        idPayment: paymentId,
        statusVerifikasi: newPaymentStatus,
      );

      if (!mounted) {
        return;
      }

      if (!paymentSuccess) {
        _showMessage('Status pembayaran gagal diperbarui.', isError: true);

        return;
      }

      if (accept) {
        final bool transactionSuccess = await _apiService
            .updateTransactionStatus(transactionId, 'dibayar');

        if (!mounted) {
          return;
        }

        if (!transactionSuccess) {
          await _apiService.updatePaymentStatus(
            idPayment: paymentId,
            statusVerifikasi: 'menunggu',
          );

          _showMessage(
            'Pembayaran diterima, tetapi status transaksi gagal diperbarui.',
            isError: true,
          );

          return;
        }

        _showMessage('Pembayaran berhasil diterima.');
      } else {
        _showMessage('Pembayaran telah ditolak.', isError: true);
      }

      await _loadOrders(showLoading: false);
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage('Gagal memverifikasi pembayaran: $error', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _busyTransactionId = null;
        });
      }
    }
  }

  Future<void> _updateOrderStatus({
    required Map<String, dynamic> order,
    required String newStatus,
  }) async {
    final int? transactionId = _parseInt(order['id_transaction']);

    if (transactionId == null || _busyTransactionId != null) {
      return;
    }

    final String paymentStatus = _getPaymentStatus(order);

    final String paymentMethod = _normalizeText(order['metode_pembayaran']);

    if (newStatus == 'diproses' &&
        paymentMethod != 'cod' &&
        paymentStatus != 'diterima') {
      _showMessage(
        'Pembayaran harus diterima sebelum pesanan diproses.',
        isError: true,
      );

      return;
    }

    setState(() {
      _busyTransactionId = transactionId;
    });

    try {
      final bool success = await _apiService.updateTransactionStatus(
        transactionId,
        newStatus,
      );

      if (!mounted) {
        return;
      }

      if (!success) {
        _showMessage('Status pesanan gagal diperbarui.', isError: true);

        return;
      }

      _showMessage(
        newStatus == 'diproses'
            ? 'Pesanan mulai diproses.'
            : 'Pesanan ditandai sudah dikirim.',
      );

      await _loadOrders(showLoading: false);
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage('Gagal memperbarui pesanan: $error', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _busyTransactionId = null;
        });
      }
    }
  }

  Future<void> _showPaymentProof(Map<String, dynamic> order) async {
    final Map<String, dynamic>? payment = _getPayment(order);

    final String? proofUrl = ApiService.getPaymentProofUrl(
      payment?['bukti_transfer']?.toString(),
    );

    if (proofUrl == null) {
      _showMessage('Bukti pembayaran tidak tersedia.', isError: true);

      return;
    }

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog(
          insetPadding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                child: Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Bukti Pembayaran',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        Navigator.pop(dialogContext);
                      },
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4,
                  child: Image.network(
                    proofUrl,
                    fit: BoxFit.contain,
                    errorBuilder:
                        (
                          BuildContext context,
                          Object error,
                          StackTrace? stackTrace,
                        ) {
                          return const SizedBox(
                            height: 250,
                            child: Center(
                              child: Text('Bukti pembayaran gagal dimuat.'),
                            ),
                          );
                        },
                    loadingBuilder:
                        (
                          BuildContext context,
                          Widget child,
                          ImageChunkEvent? progress,
                        ) {
                          if (progress == null) {
                            return child;
                          }

                          return const SizedBox(
                            height: 250,
                            child: Center(
                              child: CircularProgressIndicator(
                                color: primaryGreen,
                              ),
                            ),
                          );
                        },
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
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

  Widget _buildPaymentSection(Map<String, dynamic> order) {
    final String paymentStatus = _getPaymentStatus(order);

    final String paymentMethod = _normalizeText(order['metode_pembayaran']);

    final Map<String, dynamic>? payment = _getPayment(order);

    final int? transactionId = _parseInt(order['id_transaction']);

    final bool isBusy = _busyTransactionId == transactionId;

    final String? proofUrl = ApiService.getPaymentProofUrl(
      payment?['bukti_transfer']?.toString(),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _paymentStatusColor(paymentStatus).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _paymentStatusColor(paymentStatus).withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.verified_outlined,
                color: _paymentStatusColor(paymentStatus),
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _paymentStatusLabel(paymentStatus),
                  style: TextStyle(
                    color: _paymentStatusColor(paymentStatus),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              if (payment != null)
                Text(
                  _formatRupiah(payment['jumlah_bayar']),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
          if (proofUrl != null) ...<Widget>[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  _showPaymentProof(order);
                },
                icon: const Icon(Icons.image_outlined),
                label: const Text('Lihat Bukti Pembayaran'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryGreen,
                  side: const BorderSide(color: primaryGreen),
                ),
              ),
            ),
          ],
          if (paymentMethod != 'cod' &&
              paymentStatus == 'menunggu') ...<Widget>[
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isBusy
                        ? null
                        : () {
                            _verifyPayment(order: order, accept: false);
                          },
                    icon: const Icon(Icons.close),
                    label: const Text('Tolak'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isBusy
                        ? null
                        : () {
                            _verifyPayment(order: order, accept: true);
                          },
                    icon: isBusy
                        ? const SizedBox(
                            width: 17,
                            height: 17,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.check, color: Colors.white),
                    label: const Text(
                      'Terima',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      disabledBackgroundColor: Colors.grey,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (paymentStatus == 'ditolak') ...<Widget>[
            const SizedBox(height: 8),
            const Text(
              'Pembeli perlu mengirim ulang bukti pembayaran.',
              style: TextStyle(color: Colors.red, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final int transactionId = _parseInt(order['id_transaction']) ?? 0;

    final String transactionStatus = _getTransactionStatus(order);

    final String paymentStatus = _getPaymentStatus(order);

    final String paymentMethod = _normalizeText(order['metode_pembayaran']);

    final bool paymentVerified =
        paymentMethod == 'cod' || paymentStatus == 'diterima';

    final bool canProcess =
        (transactionStatus == 'pending' || transactionStatus == 'dibayar') &&
        paymentVerified;

    final bool canShip = transactionStatus == 'diproses';

    final bool isBusy = _busyTransactionId == transactionId;

    final String buyerName =
        order['nama_pembeli']?.toString().trim().isNotEmpty == true
        ? order['nama_pembeli'].toString()
        : 'Pembeli';

    final String buyerPhone =
        order['no_telp_pembeli']?.toString().trim().isNotEmpty == true
        ? order['no_telp_pembeli'].toString()
        : '-';

    final String address =
        order['alamat_pengiriman']?.toString().trim().isNotEmpty == true
        ? order['alamat_pengiriman'].toString()
        : '-';

    final String paymentLabel =
        order['metode_pembayaran']?.toString().trim().isNotEmpty == true
        ? order['metode_pembayaran'].toString().toUpperCase()
        : '-';

    final dynamic rawItems = order['items'];

    final List<Map<String, dynamic>> items = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map(
                (Map<dynamic, dynamic> item) => Map<String, dynamic>.from(item),
              )
              .toList()
        : <Map<String, dynamic>>[];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 13),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Pesanan #$transactionId',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        buyerName,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _transactionStatusColor(
                      transactionStatus,
                    ).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _transactionStatusLabel(transactionStatus),
                    style: TextStyle(
                      color: _transactionStatusColor(transactionStatus),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.grey.shade200),
          ...items.map(_buildOrderItem),
          Divider(height: 1, color: Colors.grey.shade200),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: <Widget>[
                _buildInfoRow(
                  icon: Icons.phone_outlined,
                  label: 'Telepon',
                  value: buyerPhone,
                ),
                const SizedBox(height: 9),
                _buildInfoRow(
                  icon: Icons.location_on_outlined,
                  label: 'Alamat',
                  value: address,
                ),
                const SizedBox(height: 9),
                _buildInfoRow(
                  icon: Icons.payments_outlined,
                  label: 'Pembayaran',
                  value: paymentLabel,
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Total pesanan toko',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      _formatRupiah(order['total_penjual']),
                      style: const TextStyle(
                        color: primaryGreen,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildPaymentSection(order),
                if (canProcess || canShip) ...<Widget>[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton.icon(
                      onPressed: isBusy
                          ? null
                          : () {
                              _updateOrderStatus(
                                order: order,
                                newStatus: canProcess ? 'diproses' : 'dikirim',
                              );
                            },
                      icon: isBusy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Icon(
                              canProcess
                                  ? Icons.inventory_2_outlined
                                  : Icons.local_shipping_outlined,
                              color: Colors.white,
                            ),
                      label: Text(
                        isBusy
                            ? 'Memperbarui...'
                            : canProcess
                            ? 'Proses Pesanan'
                            : 'Kirim Pesanan',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryGreen,
                        disabledBackgroundColor: Colors.grey,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderItem(Map<String, dynamic> item) {
    final String? imageUrl = ApiService.getFileUrl(item['gambar']?.toString());

    final String productName = item['nama_product']?.toString() ?? 'Produk';

    final int quantity = _parseInt(item['jumlah']) ?? 0;

    final String unit = item['satuan']?.toString() ?? 'pcs';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: imageUrl != null
                ? Image.network(
                    imageUrl,
                    width: 66,
                    height: 66,
                    fit: BoxFit.cover,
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
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$quantity $unit × '
                  '${_formatRupiah(item['harga_satuan'])}',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                ),
                const SizedBox(height: 5),
                Text(
                  _formatRupiah(item['subtotal']),
                  style: const TextStyle(
                    color: primaryGreen,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _imageFallback() {
    return Container(
      width: 66,
      height: 66,
      color: lightGreen,
      child: const Icon(Icons.inventory_2_outlined, color: primaryGreen),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 18, color: primaryGreen),
        const SizedBox(width: 9),
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _buildTab({
    required List<Map<String, dynamic>> orders,
    required IconData emptyIcon,
    required String emptyTitle,
    required String emptyDescription,
  }) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: primaryGreen),
      );
    }

    if (_errorMessage != null) {
      return RefreshIndicator(
        color: primaryGreen,
        onRefresh: () {
          return _loadOrders(showLoading: false);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(30),
          children: <Widget>[
            const SizedBox(height: 100),
            const Icon(Icons.error_outline, size: 62, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    if (orders.isEmpty) {
      return RefreshIndicator(
        color: primaryGreen,
        onRefresh: () {
          return _loadOrders(showLoading: false);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: <Widget>[
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.66,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 100,
                        height: 100,
                        decoration: const BoxDecoration(
                          color: lightGreen,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(emptyIcon, size: 48, color: primaryGreen),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        emptyTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        emptyDescription,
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

    return RefreshIndicator(
      color: primaryGreen,
      onRefresh: () {
        return _loadOrders(showLoading: false);
      },
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        itemCount: orders.length,
        separatorBuilder: (BuildContext context, int index) {
          return const SizedBox(height: 12);
        },
        itemBuilder: (BuildContext context, int index) {
          return _buildOrderCard(orders[index]);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> newOrders = _filterOrders(<String>{
      'pending',
      'dibayar',
    });

    final List<Map<String, dynamic>> processedOrders = _filterOrders(<String>{
      'diproses',
    });

    final List<Map<String, dynamic>> shippedOrders = _filterOrders(<String>{
      'dikirim',
    });

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          title: const Text(
            'Pesanan Masuk',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          actions: <Widget>[
            IconButton(
              onPressed: _isLoading ? null : _loadOrders,
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: const TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: <Widget>[
              Tab(text: 'Baru'),
              Tab(text: 'Diproses'),
              Tab(text: 'Dikirim'),
            ],
          ),
        ),
        body: TabBarView(
          children: <Widget>[
            _buildTab(
              orders: newOrders,
              emptyIcon: Icons.receipt_long_outlined,
              emptyTitle: 'Belum Ada Pesanan Baru',
              emptyDescription:
                  'Pesanan baru dari pembeli akan ditampilkan di halaman ini.',
            ),
            _buildTab(
              orders: processedOrders,
              emptyIcon: Icons.inventory_2_outlined,
              emptyTitle: 'Belum Ada Pesanan Diproses',
              emptyDescription:
                  'Pesanan yang sedang disiapkan akan ditampilkan di sini.',
            ),
            _buildTab(
              orders: shippedOrders,
              emptyIcon: Icons.local_shipping_outlined,
              emptyTitle: 'Belum Ada Pesanan Dikirim',
              emptyDescription:
                  'Pesanan yang telah dikirim akan ditampilkan di sini.',
            ),
          ],
        ),
      ),
    );
  }
}
