import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:komotia/shared/provider/auth_provider.dart';
import 'package:komotia/shared/service/api_service.dart';

class BuyerOrdersPage extends StatefulWidget {
  final int initialIndex;

  const BuyerOrdersPage({super.key, this.initialIndex = 0});

  @override
  State<BuyerOrdersPage> createState() => _BuyerOrdersPageState();
}

class _BuyerOrdersPageState extends State<BuyerOrdersPage> {
  static const Color primaryGreen = Color(0xFF4B5320);

  static const Color lightGreen = Color(0xFFE5F0D3);

  static const Color backgroundColor = Color(0xFFF2F3EC);

  List<Map<String, dynamic>> _orders = <Map<String, dynamic>>[];

  bool _isLoading = true;
  String? _errorMessage;
  int? _confirmingTransactionId;

  int get _safeInitialIndex {
    if (widget.initialIndex < 0) {
      return 0;
    }

    if (widget.initialIndex > 2) {
      return 2;
    }

    return widget.initialIndex;
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadOrders();
    });
  }

  Future<Map<String, String>> _getHeaders() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    final String? token = prefs.getString('token');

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
    } catch (_) {
      return <String, dynamic>{};
    }

    return <String, dynamic>{};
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

  String _normalizeStatus(dynamic value) {
    return value?.toString().trim().toLowerCase() ?? 'pending';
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

  String _statusLabel(String status) {
    switch (status) {
      case 'dibayar':
        return 'Sudah Dibayar';

      case 'diproses':
        return 'Sedang Diproses';

      case 'dikirim':
        return 'Sedang Dikirim';

      case 'selesai':
        return 'Selesai';

      case 'dibatalkan':
        return 'Dibatalkan';

      default:
        return 'Menunggu Diproses';
    }
  }

  Color _statusColor(String status) {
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

  List<Map<String, dynamic>> _filterOrders(Set<String> statuses) {
    return _orders.where((Map<String, dynamic> order) {
      return statuses.contains(_normalizeStatus(order['status']));
    }).toList();
  }

  Future<void> _loadOrders({bool showLoading = true}) async {
    final int? buyerId = context.read<AuthProvider>().userId;

    if (buyerId == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage =
              'ID pembeli tidak ditemukan. '
              'Silakan login kembali.';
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
      final http.Response response = await http.get(
        Uri.parse(
          '${ApiService.baseUrl}/'
          'transactions/buyer/$buyerId',
        ),
        headers: await _getHeaders(),
      );

      final Map<String, dynamic> data = _decodeMap(response.body);

      if (!mounted) {
        return;
      }

      if (response.statusCode != 200) {
        setState(() {
          _errorMessage =
              data['message']?.toString() ??
              'Pesanan gagal dimuat. '
                  'Status ${response.statusCode}.';
        });

        return;
      }

      final dynamic rawOrders = data['orders'];

      final List<Map<String, dynamic>> parsedOrders = rawOrders is List
          ? rawOrders
                .whereType<Map>()
                .map(
                  (Map<dynamic, dynamic> order) =>
                      Map<String, dynamic>.from(order),
                )
                .toList()
          : <Map<String, dynamic>>[];

      setState(() {
        _orders = parsedOrders;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage =
            'Gagal mengambil pesanan: '
            '$error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showConfirmDialog(Map<String, dynamic> order) async {
    final int? transactionId = _parseInt(order['id_transaction']);

    if (transactionId == null) {
      _showMessage('ID transaksi tidak valid.', isError: true);

      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Konfirmasi Pesanan'),
          content: Text(
            'Pastikan pesanan '
            '#$transactionId sudah diterima '
            'dengan baik. Setelah dikonfirmasi, '
            'status pesanan akan menjadi selesai.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Belum'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryGreen,
                foregroundColor: Colors.white,
              ),
              child: const Text('Pesanan Diterima'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _confirmOrderComplete(transactionId);
    }
  }

  Future<void> _confirmOrderComplete(int transactionId) async {
    if (_confirmingTransactionId != null) {
      return;
    }

    final int? buyerId = context.read<AuthProvider>().userId;

    if (buyerId == null) {
      _showMessage('ID pembeli tidak ditemukan.', isError: true);

      return;
    }

    setState(() {
      _confirmingTransactionId = transactionId;
    });

    try {
      final http.Response response = await http.patch(
        Uri.parse(
          '${ApiService.baseUrl}/'
          'transactions/$transactionId/'
          'confirm-complete',
        ),
        headers: await _getHeaders(),
        body: jsonEncode(<String, dynamic>{'id_user': buyerId}),
      );

      final Map<String, dynamic> data = _decodeMap(response.body);

      if (!mounted) {
        return;
      }

      if (response.statusCode != 200 || data['success'] != true) {
        _showMessage(
          data['message']?.toString() ?? 'Pesanan gagal diselesaikan.',
          isError: true,
        );

        return;
      }

      _showMessage(
        data['message']?.toString() ?? 'Pesanan berhasil diselesaikan.',
      );

      await _loadOrders(showLoading: false);
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage(
        'Gagal mengonfirmasi pesanan: '
        '$error',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _confirmingTransactionId = null;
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
            const Icon(Icons.error_outline, color: Colors.red, size: 62),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: OutlinedButton.icon(
                onPressed: _loadOrders,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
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
                        child: Icon(emptyIcon, color: primaryGreen, size: 48),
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

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final int transactionId = _parseInt(order['id_transaction']) ?? 0;

    final String status = _normalizeStatus(order['status']);

    final dynamic rawItems = order['items'];

    final List<Map<String, dynamic>> items = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map(
                (Map<dynamic, dynamic> item) => Map<String, dynamic>.from(item),
              )
              .toList()
        : <Map<String, dynamic>>[];

    final bool isConfirming = _confirmingTransactionId == transactionId;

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
                  child: Text(
                    'Pesanan '
                    '#$transactionId',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _statusColor(status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(status),
                    style: TextStyle(
                      color: _statusColor(status),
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
                  icon: Icons.location_on_outlined,
                  label: 'Alamat',
                  value: order['alamat_pengiriman']?.toString() ?? '-',
                ),
                const SizedBox(height: 9),
                _buildInfoRow(
                  icon: Icons.payments_outlined,
                  label: 'Pembayaran',
                  value:
                      order['metode_pembayaran']?.toString().toUpperCase() ??
                      '-',
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Total pembayaran',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      _formatRupiah(order['total_harga']),
                      style: const TextStyle(
                        color: primaryGreen,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                if (status == 'dikirim') ...<Widget>[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: lightGreen,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      children: <Widget>[
                        Icon(Icons.info_outline, color: primaryGreen, size: 19),
                        SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'Konfirmasi hanya '
                            'setelah barang benar-benar '
                            'sudah diterima.',
                            style: TextStyle(color: primaryGreen, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: isConfirming
                          ? null
                          : () {
                              _showConfirmDialog(order);
                            },
                      icon: isConfirming
                          ? const SizedBox(
                              width: 19,
                              height: 19,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(
                              Icons.check_circle_outline,
                              color: Colors.white,
                            ),
                      label: Text(
                        isConfirming
                            ? 'Mengonfirmasi...'
                            : 'Pesanan Sudah Diterima',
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

    final String storeName = item['nama_toko']?.toString() ?? 'Toko Komotia';

    final int quantity = _parseInt(item['jumlah']) ?? 0;

    final String unit = item['satuan']?.toString() ?? 'pcs';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: imageUrl != null
                ? Image.network(
                    imageUrl,
                    width: 68,
                    height: 68,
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
                const SizedBox(height: 4),
                Text(
                  storeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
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
      width: 68,
      height: 68,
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
        Icon(icon, color: primaryGreen, size: 18),
        const SizedBox(width: 9),
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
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

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> packedOrders = _filterOrders(<String>{
      'pending',
      'dibayar',
      'diproses',
    });

    final List<Map<String, dynamic>> shippedOrders = _filterOrders(<String>{
      'dikirim',
    });

    final List<Map<String, dynamic>> completedOrders = _filterOrders(<String>{
      'selesai',
    });

    return DefaultTabController(
      length: 3,
      initialIndex: _safeInitialIndex,
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          title: const Text(
            'Pesanan Saya',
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
              Tab(text: 'Dikemas'),
              Tab(text: 'Dikirim'),
              Tab(text: 'Selesai'),
            ],
          ),
        ),
        body: TabBarView(
          children: <Widget>[
            _buildTab(
              orders: packedOrders,
              emptyIcon: Icons.inventory_2_outlined,
              emptyTitle: 'Belum Ada Pesanan Dikemas',
              emptyDescription:
                  'Pesanan yang sedang '
                  'diproses penjual akan '
                  'ditampilkan di sini.',
            ),
            _buildTab(
              orders: shippedOrders,
              emptyIcon: Icons.local_shipping_outlined,
              emptyTitle: 'Belum Ada Pesanan Dikirim',
              emptyDescription:
                  'Pesanan yang sedang dalam '
                  'pengiriman akan ditampilkan '
                  'di sini.',
            ),
            _buildTab(
              orders: completedOrders,
              emptyIcon: Icons.check_circle_outline,
              emptyTitle: 'Belum Ada Pesanan Selesai',
              emptyDescription:
                  'Pesanan yang telah kamu '
                  'konfirmasi akan ditampilkan '
                  'di sini.',
            ),
          ],
        ),
      ),
    );
  }
}
