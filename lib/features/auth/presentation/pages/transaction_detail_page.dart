import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:komotia/shared/service/api_service.dart';

class TransactionDetailPage extends StatefulWidget {
  final Map<String, dynamic> transaction;

  const TransactionDetailPage({super.key, required this.transaction});

  @override
  State<TransactionDetailPage> createState() => _TransactionDetailPageState();
}

class _TransactionDetailPageState extends State<TransactionDetailPage> {
  static const Color primaryGreen = Color(0xFF4B5320);

  List<dynamic> _details = [];
  Map<String, dynamic>? _payment;

  bool _isLoading = true;
  bool _isUploadingPayment = false;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  int? _parseInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    if (value == null) {
      return null;
    }

    return int.tryParse(value.toString().replaceAll('.', ''));
  }

  double? _parseDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    if (value == null) {
      return null;
    }

    return double.tryParse(value.toString().replaceAll(',', '.'));
  }

  Future<void> _loadDetails() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    final int? idTransaction = _parseInt(widget.transaction['id_transaction']);

    if (idTransaction == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ID transaksi tidak valid.'),
            backgroundColor: Colors.red,
          ),
        );
      }

      return;
    }

    final ApiService apiService = ApiService();

    final List<dynamic> details = await apiService.getTransactionDetails(
      idTransaction,
    );

    final Map<String, dynamic>? payment = await apiService
        .getPaymentByTransaction(idTransaction);

    if (!mounted) {
      return;
    }

    setState(() {
      _details = details;
      _payment = payment;
      _isLoading = false;
    });
  }

  Future<ImageSource?> _showPaymentSourceOptions() {
    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext bottomSheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Upload Bukti Pembayaran',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D2D2D),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pilih sumber foto bukti pembayaran',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 20),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE5F0D3),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: primaryGreen,
                    ),
                  ),
                  title: const Text(
                    'Ambil dari Kamera',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Foto bukti pembayaran sekarang'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(bottomSheetContext, ImageSource.camera);
                  },
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE5F0D3),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.photo_library_outlined,
                      color: primaryGreen,
                    ),
                  ),
                  title: const Text(
                    'Pilih dari Galeri',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Pilih bukti yang sudah tersimpan'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(bottomSheetContext, ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _continuePayment() async {
    if (_isUploadingPayment) {
      return;
    }

    final int? idTransaction = _parseInt(widget.transaction['id_transaction']);

    final double? totalBayar = _parseDouble(widget.transaction['total_harga']);

    final String paymentMethod =
        widget.transaction['metode_pembayaran']
            ?.toString()
            .trim()
            .toLowerCase() ??
        '';

    if (idTransaction == null || totalBayar == null || totalBayar <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data transaksi tidak valid.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (paymentMethod == 'cod') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pembayaran COD tidak memerlukan bukti pembayaran.'),
          backgroundColor: primaryGreen,
        ),
      );
      return;
    }

    final ImageSource? source = await _showPaymentSourceOptions();

    if (source == null) {
      return;
    }

    try {
      final ImagePicker picker = ImagePicker();

      final XFile? paymentProof = await picker.pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );

      if (paymentProof == null || !mounted) {
        return;
      }

      setState(() {
        _isUploadingPayment = true;
      });

      final ApiService apiService = ApiService();

      final int? idPayment = await apiService.createPayment(
        idTransaction: idTransaction,
        jumlahBayar: totalBayar,
        buktiTransfer: paymentProof,
      );

      if (idPayment == null) {
        throw Exception('Bukti pembayaran gagal dikirim.');
      }

      final bool statusUpdated = await apiService.updateTransactionStatus(
        idTransaction,
        'dibayar',
      );

      final Map<String, dynamic>? payment = await apiService
          .getPaymentByTransaction(idTransaction);

      if (!mounted) {
        return;
      }

      setState(() {
        _payment = payment;

        if (statusUpdated) {
          widget.transaction['status'] = 'dibayar';
        }
      });

      if (statusUpdated) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bukti pembayaran berhasil dikirim.'),
            backgroundColor: primaryGreen,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Bukti pembayaran berhasil dikirim, tetapi status transaksi belum diperbarui.',
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal melanjutkan pembayaran: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingPayment = false;
        });
      }
    }
  }

  Color _getStatusColor(String? status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'dibayar':
        return Colors.blue;
      case 'dikemas':
        return Colors.indigo;
      case 'dikirim':
        return Colors.teal;
      case 'selesai':
        return primaryGreen;
      case 'dibatalkan':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusLabel(String? status) {
    switch (status) {
      case 'pending':
        return 'Menunggu';
      case 'dibayar':
        return 'Dibayar';
      case 'dikemas':
        return 'Dikemas';
      case 'dikirim':
        return 'Dikirim';
      case 'selesai':
        return 'Selesai';
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        return status ?? '-';
    }
  }

  IconData _getStatusIcon(String? status) {
    switch (status) {
      case 'pending':
        return Icons.schedule;
      case 'dibayar':
        return Icons.payment;
      case 'dikemas':
        return Icons.inventory_2;
      case 'dikirim':
        return Icons.local_shipping;
      case 'selesai':
        return Icons.check_circle;
      case 'dibatalkan':
        return Icons.cancel;
      default:
        return Icons.help_outline;
    }
  }

  String _getPaymentLabel(String? method) {
    const Map<String, String> labels = {
      'transfer_bank': 'Transfer Bank',
      'bca': 'BCA',
      'bri': 'BRI',
      'mandiri': 'Mandiri',
      'gopay': 'GoPay',
      'ovo': 'OVO',
      'dana': 'DANA',
      'spay': 'ShopeePay',
      'shopeepay': 'ShopeePay',
      'qris': 'QRIS',
      'cod': 'COD',
    };

    return labels[method] ?? method ?? '-';
  }

  String _getVerifLabel(String? status) {
    switch (status) {
      case 'menunggu':
        return 'Menunggu Verifikasi';
      case 'diterima':
        return 'Diterima';
      case 'ditolak':
        return 'Ditolak';
      default:
        return status ?? '-';
    }
  }

  Color _getVerifColor(String? status) {
    switch (status) {
      case 'menunggu':
        return Colors.orange;
      case 'diterima':
        return primaryGreen;
      case 'ditolak':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString.trim().isEmpty) {
      return '-';
    }

    final DateTime? date = DateTime.tryParse(dateString);

    if (date == null) {
      return dateString;
    }

    const List<String> months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agt',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    final String hour = date.hour.toString().padLeft(2, '0');

    final String minute = date.minute.toString().padLeft(2, '0');

    return '${date.day} '
        '${months[date.month]} '
        '${date.year}, '
        '$hour:$minute';
  }

  String _formatCurrency(dynamic value) {
    if (value == null) {
      return 'Rp 0';
    }

    final double number = _parseDouble(value) ?? 0;

    final String digits = number.toInt().toString();

    final String formatted = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (Match match) => '.',
    );

    return 'Rp $formatted';
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> transaction = widget.transaction;

    final String status =
        transaction['status']?.toString().trim().toLowerCase() ?? '';

    final String paymentMethod =
        transaction['metode_pembayaran']?.toString().trim().toLowerCase() ?? '';

    final Color statusColor = _getStatusColor(status);

    final bool canContinuePayment =
        status == 'pending' && _payment == null && paymentMethod != 'cod';

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F6),
      appBar: AppBar(
        backgroundColor: primaryGreen,
        elevation: 0,
        title: Text(
          '#TRX-${(transaction['id_transaction'] ?? 0).toString().padLeft(5, '0')}',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: primaryGreen))
          : RefreshIndicator(
              color: primaryGreen,
              onRefresh: _loadDetails,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            statusColor.withValues(alpha: 0.15),
                            statusColor.withValues(alpha: 0.05),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              _getStatusIcon(status),
                              color: statusColor,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Status Pesanan',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _getStatusLabel(status),
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: statusColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    _buildSectionCard(
                      title: 'Informasi Transaksi',
                      icon: Icons.info_outline,
                      child: Column(
                        children: [
                          _buildInfoRow(
                            'Tanggal',
                            _formatDate(
                              transaction['tanggal_transaksi']?.toString(),
                            ),
                          ),
                          _buildInfoRow(
                            'Metode Bayar',
                            _getPaymentLabel(
                              transaction['metode_pembayaran']?.toString(),
                            ),
                          ),
                          _buildInfoRow(
                            'Total',
                            _formatCurrency(transaction['total_harga']),
                          ),
                          if (transaction['alamat_pengiriman'] != null)
                            _buildInfoRow(
                              'Alamat',
                              transaction['alamat_pengiriman'].toString(),
                            ),
                          if (transaction['catatan'] != null &&
                              transaction['catatan']
                                  .toString()
                                  .trim()
                                  .isNotEmpty)
                            _buildInfoRow(
                              'Catatan',
                              transaction['catatan'].toString(),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    _buildSectionCard(
                      title: 'Item Pesanan (${_details.length})',
                      icon: Icons.shopping_bag_outlined,
                      child: Column(
                        children: _details.isEmpty
                            ? const [
                                Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Text(
                                    'Tidak ada detail item',
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                ),
                              ]
                            : _details.map((dynamic detail) {
                                if (detail is! Map) {
                                  return const SizedBox.shrink();
                                }

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE5F0D3),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.inventory_2,
                                          color: primaryGreen,
                                          size: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Product #${detail['id_product']}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13,
                                              ),
                                            ),
                                            Text(
                                              '${detail['jumlah']}x × ${_formatCurrency(detail['harga_satuan'])}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        _formatCurrency(detail['subtotal']),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                      ),
                    ),

                    if (_payment != null) ...[
                      const SizedBox(height: 16),
                      _buildSectionCard(
                        title: 'Informasi Pembayaran',
                        icon: Icons.payment_outlined,
                        child: Column(
                          children: [
                            _buildInfoRow(
                              'Tanggal Bayar',
                              _formatDate(
                                _payment!['tanggal_bayar']?.toString(),
                              ),
                            ),
                            _buildInfoRow(
                              'Jumlah Bayar',
                              _formatCurrency(_payment!['jumlah_bayar']),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Status Verifikasi',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _getVerifColor(
                                        _payment!['status_verifikasi']
                                            ?.toString(),
                                      ).withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      _getVerifLabel(
                                        _payment!['status_verifikasi']
                                            ?.toString(),
                                      ),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: _getVerifColor(
                                          _payment!['status_verifikasi']
                                              ?.toString(),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_payment!['catatan_admin'] != null &&
                                _payment!['catatan_admin']
                                    .toString()
                                    .trim()
                                    .isNotEmpty)
                              _buildInfoRow(
                                'Catatan Admin',
                                _payment!['catatan_admin'].toString(),
                              ),
                          ],
                        ),
                      ),
                    ],

                    if (canContinuePayment) ...[
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.upload_file_outlined,
                              size: 38,
                              color: primaryGreen,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Pembayaran Belum Diselesaikan',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Upload bukti pembayaran untuk melanjutkan pesanan ini.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.5,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: ElevatedButton.icon(
                                onPressed: _isUploadingPayment
                                    ? null
                                    : _continuePayment,
                                icon: _isUploadingPayment
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.payment_outlined,
                                        color: Colors.white,
                                      ),
                                label: Text(
                                  _isUploadingPayment
                                      ? 'Mengirim Pembayaran...'
                                      : 'Lanjutkan Pembayaran',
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
                                  elevation: 0,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    if (status == 'pending' && paymentMethod == 'cod') ...[
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5F0D3),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.local_shipping_outlined,
                              color: primaryGreen,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Pesanan COD tidak memerlukan upload bukti pembayaran.',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: primaryGreen,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 32),
                  ],
                ),
              ),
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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: primaryGreen, size: 20),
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
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
