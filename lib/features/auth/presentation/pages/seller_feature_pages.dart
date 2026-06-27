import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:komotia/shared/provider/auth_provider.dart';
import 'package:komotia/shared/service/api_service.dart';

const Color sellerGreen = Color(0xFF4B5320);

const Color sellerBackground = Color(0xFFF2F3EC);

const Color sellerLightGreen = Color(0xFFE5F0D3);

// =====================================================
// PESANAN MASUK
// =====================================================

class IncomingOrdersPage extends StatefulWidget {
  const IncomingOrdersPage({super.key});

  @override
  State<IncomingOrdersPage> createState() => _IncomingOrdersPageState();
}

class _IncomingOrdersPageState extends State<IncomingOrdersPage> {
  final ApiService _apiService = ApiService();

  List<Map<String, dynamic>> _orders = <Map<String, dynamic>>[];

  bool _isLoading = true;
  int? _updatingTransactionId;
  String? _errorMessage;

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

  String _normalizeStatus(dynamic value) {
    return value?.toString().trim().toLowerCase() ?? 'pending';
  }

  String _statusLabel(String status) {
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
        return sellerGreen;
    }
  }

  List<Map<String, dynamic>> _ordersByStatus(Set<String> statuses) {
    return _orders.where((Map<String, dynamic> order) {
      return statuses.contains(_normalizeStatus(order['status']));
    }).toList();
  }

  Future<void> _loadOrders({bool showLoading = true}) async {
    final int? sellerId = context.read<AuthProvider>().userId;

    if (sellerId == null) {
      if (mounted) {
        setState(() {
          _orders = <Map<String, dynamic>>[];

          _isLoading = false;

          _errorMessage =
              'ID penjual tidak '
              'ditemukan. Silakan '
              'login kembali.';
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
      final List<Map<String, dynamic>> result = await _apiService
          .getSellerOrders(sellerId);

      if (!mounted) {
        return;
      }

      setState(() {
        _orders = result;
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

  Future<void> _updateOrderStatus({
    required int transactionId,
    required String newStatus,
  }) async {
    if (_updatingTransactionId != null) {
      return;
    }

    setState(() {
      _updatingTransactionId = transactionId;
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
        _showMessage(
          'Status pesanan gagal '
          'diperbarui.',
          isError: true,
        );

        return;
      }

      _showMessage(
        newStatus == 'diproses'
            ? 'Pesanan mulai diproses.'
            : 'Pesanan ditandai sudah '
                  'dikirim.',
      );

      await _loadOrders(showLoading: false);
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage(
        'Gagal memperbarui pesanan: '
        '$error',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _updatingTransactionId = null;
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
        backgroundColor: isError ? Colors.red : sellerGreen,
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
      return const Center(child: CircularProgressIndicator(color: sellerGreen));
    }

    if (_errorMessage != null) {
      return RefreshIndicator(
        color: sellerGreen,
        onRefresh: () => _loadOrders(showLoading: false),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(28),
          children: <Widget>[
            const SizedBox(height: 110),
            const Icon(Icons.error_outline, size: 62, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.red,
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
        color: sellerGreen,
        onRefresh: () => _loadOrders(showLoading: false),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: <Widget>[
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.66,
              child: _EmptyOrderState(
                icon: emptyIcon,
                title: emptyTitle,
                description: emptyDescription,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: sellerGreen,
      onRefresh: () => _loadOrders(showLoading: false),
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

    final String paymentMethod =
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

    final bool isUpdating = _updatingTransactionId == transactionId;

    final bool canProcess = status == 'pending' || status == 'dibayar';

    final bool canShip = status == 'diproses';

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
                        'Pesanan '
                        '#$transactionId',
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
                _buildOrderInfoRow(
                  icon: Icons.phone_outlined,
                  label: 'Telepon',
                  value: buyerPhone,
                ),
                const SizedBox(height: 9),
                _buildOrderInfoRow(
                  icon: Icons.location_on_outlined,
                  label: 'Alamat',
                  value: address,
                ),
                const SizedBox(height: 9),
                _buildOrderInfoRow(
                  icon: Icons.payments_outlined,
                  label: 'Pembayaran',
                  value: paymentMethod,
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
                        color: sellerGreen,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                if (canProcess || canShip) ...<Widget>[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton.icon(
                      onPressed: isUpdating
                          ? null
                          : () {
                              _updateOrderStatus(
                                transactionId: transactionId,
                                newStatus: canProcess ? 'diproses' : 'dikirim',
                              );
                            },
                      icon: isUpdating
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
                        isUpdating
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
                        backgroundColor: sellerGreen,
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
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 4),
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
                          return _buildProductImageFallback();
                        },
                  )
                : _buildProductImageFallback(),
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
                    color: sellerGreen,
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

  Widget _buildProductImageFallback() {
    return Container(
      width: 66,
      height: 66,
      color: sellerLightGreen,
      child: const Icon(Icons.inventory_2_outlined, color: sellerGreen),
    );
  }

  Widget _buildOrderInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 18, color: sellerGreen),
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

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> newOrders = _ordersByStatus(<String>{
      'pending',
      'dibayar',
    });

    final List<Map<String, dynamic>> processedOrders = _ordersByStatus(<String>{
      'diproses',
    });

    final List<Map<String, dynamic>> shippedOrders = _ordersByStatus(<String>{
      'dikirim',
    });

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: sellerBackground,
        appBar: AppBar(
          backgroundColor: sellerGreen,
          foregroundColor: Colors.white,
          title: const Text(
            'Pesanan Masuk',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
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
                  'Pesanan baru dari pembeli '
                  'akan ditampilkan di '
                  'halaman ini.',
            ),
            _buildTab(
              orders: processedOrders,
              emptyIcon: Icons.inventory_2_outlined,
              emptyTitle: 'Belum Ada Pesanan Diproses',
              emptyDescription:
                  'Pesanan yang sedang kamu '
                  'siapkan akan ditampilkan '
                  'di sini.',
            ),
            _buildTab(
              orders: shippedOrders,
              emptyIcon: Icons.local_shipping_outlined,
              emptyTitle: 'Belum Ada Pesanan Dikirim',
              emptyDescription:
                  'Pesanan yang sudah dikirim '
                  'akan ditampilkan di sini.',
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyOrderState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _EmptyOrderState({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 100,
              height: 100,
              decoration: const BoxDecoration(
                color: sellerLightGreen,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 48, color: sellerGreen),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D2D2D),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// SALDO PENJUALAN
// =====================================================

class SellerBalancePage extends StatefulWidget {
  const SellerBalancePage({super.key});

  @override
  State<SellerBalancePage> createState() => _SellerBalancePageState();
}

class _SellerBalancePageState extends State<SellerBalancePage> {
  bool _isBalanceVisible = true;

  void _toggleBalance() {
    setState(() {
      _isBalanceVisible = !_isBalanceVisible;
    });
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Fitur $feature akan '
          'segera tersedia.',
        ),
        backgroundColor: sellerGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: sellerBackground,
      appBar: AppBar(
        backgroundColor: sellerGreen,
        foregroundColor: Colors.white,
        title: const Text(
          'Saldo Penjualan',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: sellerGreen,
              borderRadius: BorderRadius.circular(20),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: sellerGreen.withValues(alpha: 0.25),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const CircleAvatar(
                      backgroundColor: Colors.white24,
                      child: Icon(
                        Icons.account_balance_wallet_outlined,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Saldo Tersedia',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _toggleBalance,
                      icon: Icon(
                        _isBalanceVisible
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    _isBalanceVisible ? 'Rp 0' : 'Rp •••••••',
                    key: ValueKey<bool>(_isBalanceVisible),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 29,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Saldo hasil penjualan '
                  'yang dapat ditarik',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: () => _showComingSoon('Tarik Saldo'),
                    icon: const Icon(Icons.account_balance_outlined),
                    label: const Text(
                      'Tarik Saldo',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: sellerGreen,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Ringkasan Saldo',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const _BalanceInfoTile(
            icon: Icons.payments_outlined,
            title: 'Total Penjualan',
            value: 'Rp 0',
          ),
          const SizedBox(height: 10),
          const _BalanceInfoTile(
            icon: Icons.hourglass_top_outlined,
            title: 'Saldo Tertahan',
            value: 'Rp 0',
          ),
          const SizedBox(height: 10),
          const _BalanceInfoTile(
            icon: Icons.history,
            title: 'Sudah Ditarik',
            value: 'Rp 0',
          ),
          const SizedBox(height: 24),
          const Text(
            'Riwayat Saldo',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 30),
          const Icon(Icons.receipt_long_outlined, size: 58, color: Colors.grey),
          const SizedBox(height: 12),
          const Text(
            'Belum ada riwayat saldo',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _BalanceInfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _BalanceInfoTile({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: sellerLightGreen,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: sellerGreen, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: sellerGreen,
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// PENGATURAN TOKO
// =====================================================

class StoreSettingsPage extends StatefulWidget {
  const StoreSettingsPage({super.key});

  @override
  State<StoreSettingsPage> createState() => _StoreSettingsPageState();
}

class _StoreSettingsPageState extends State<StoreSettingsPage> {
  final TextEditingController _storeNameController = TextEditingController();

  final TextEditingController _phoneController = TextEditingController();

  final TextEditingController _addressController = TextEditingController();

  final TextEditingController _descriptionController = TextEditingController();

  String? _storeLogoPath;

  bool _isStoreOpen = true;
  bool _isSaving = false;
  bool _isLoadingStore = true;
  bool _isUploadingLogo = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadStoreData();
    });
  }

  @override
  void dispose() {
    _storeNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  bool _parseStoreStatus(dynamic value) {
    return value == true ||
        value == 1 ||
        value?.toString() == '1' ||
        value?.toString().toLowerCase() == 'true';
  }

  void _applyStoreData(Map<String, dynamic> store) {
    if (store.containsKey('logo_toko')) {
      final String? logo = store['logo_toko']?.toString().trim();

      _storeLogoPath = logo == null || logo.isEmpty ? null : logo;
    }

    if (store.containsKey('nama_toko')) {
      _storeNameController.text = store['nama_toko']?.toString() ?? '';
    }

    if (store.containsKey('no_telp')) {
      _phoneController.text = store['no_telp']?.toString() ?? '';
    }

    if (store.containsKey('alamat')) {
      _addressController.text = store['alamat']?.toString() ?? '';
    }

    if (store.containsKey('deskripsi_toko')) {
      _descriptionController.text = store['deskripsi_toko']?.toString() ?? '';
    }

    if (store.containsKey('status_toko')) {
      _isStoreOpen = _parseStoreStatus(store['status_toko']);
    }
  }

  Future<void> _loadStoreData({bool showLoading = true}) async {
    final int? userId = context.read<AuthProvider>().userId;

    if (userId == null) {
      if (mounted) {
        setState(() {
          _isLoadingStore = false;
        });

        _showMessage(
          'ID pengguna tidak '
          'ditemukan. Silakan login '
          'kembali.',
          isError: true,
        );
      }

      return;
    }

    if (showLoading && mounted) {
      setState(() {
        _isLoadingStore = true;
      });
    }

    try {
      final Map<String, dynamic>? user = await ApiService().getUserById(userId);

      if (!mounted) {
        return;
      }

      if (user == null) {
        _showMessage('Data toko gagal dimuat.', isError: true);

        return;
      }

      setState(() {
        _applyStoreData(user);
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage(
        'Gagal mengambil data toko: '
        '$error',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingStore = false;
        });
      }
    }
  }

  Future<void> _showLogoOptions() async {
    if (_isUploadingLogo) {
      return;
    }

    await showModalBottomSheet<void>(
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
              children: <Widget>[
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
                  'Logo Toko',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 18),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: sellerLightGreen,
                    child: Icon(Icons.camera_alt_outlined, color: sellerGreen),
                  ),
                  title: const Text(
                    'Ambil dari Kamera',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () {
                    Navigator.pop(bottomSheetContext);

                    _pickAndUploadLogo(ImageSource.camera);
                  },
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: sellerLightGreen,
                    child: Icon(
                      Icons.photo_library_outlined,
                      color: sellerGreen,
                    ),
                  ),
                  title: const Text(
                    'Pilih dari Galeri',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () {
                    Navigator.pop(bottomSheetContext);

                    _pickAndUploadLogo(ImageSource.gallery);
                  },
                ),
                if (_storeLogoPath != null &&
                    _storeLogoPath!.trim().isNotEmpty) ...<Widget>[
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFFFE5E5),
                      child: Icon(Icons.delete_outline, color: Colors.red),
                    ),
                    title: const Text(
                      'Hapus Logo Toko',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(bottomSheetContext);

                      _confirmDeleteLogo();
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickAndUploadLogo(ImageSource source) async {
    final int? userId = context.read<AuthProvider>().userId;

    if (userId == null) {
      _showMessage(
        'ID pengguna tidak '
        'ditemukan.',
        isError: true,
      );

      return;
    }

    try {
      final XFile? selectedImage = await ImagePicker().pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 85,
        maxWidth: 1200,
        maxHeight: 1200,
      );

      if (selectedImage == null || !mounted) {
        return;
      }

      setState(() {
        _isUploadingLogo = true;
      });

      final Map<String, dynamic> result = await ApiService().uploadStoreLogo(
        userId: userId,
        image: selectedImage,
      );

      if (!mounted) {
        return;
      }

      if (result['success'] == true) {
        final String? logoPath = result['logoToko']?.toString().trim();

        setState(() {
          if (logoPath != null && logoPath.isNotEmpty) {
            _storeLogoPath = logoPath;
          }
        });

        _showMessage(
          result['message']?.toString() ??
              'Logo toko berhasil '
                  'diperbarui.',
        );
      } else {
        _showMessage(
          result['message']?.toString() ??
              'Logo toko gagal '
                  'diunggah.',
          isError: true,
        );
      }
    } catch (error) {
      if (mounted) {
        _showMessage(
          'Gagal mengunggah logo '
          'toko: $error',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingLogo = false;
        });
      }
    }
  }

  Future<void> _confirmDeleteLogo() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Logo Toko'),
          content: const Text(
            'Apakah kamu yakin ingin '
            'menghapus logo toko?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _deleteLogo();
    }
  }

  Future<void> _deleteLogo() async {
    final int? userId = context.read<AuthProvider>().userId;

    if (userId == null) {
      _showMessage(
        'ID pengguna tidak '
        'ditemukan.',
        isError: true,
      );

      return;
    }

    setState(() {
      _isUploadingLogo = true;
    });

    try {
      final Map<String, dynamic> result = await ApiService().deleteStoreLogo(
        userId: userId,
      );

      if (!mounted) {
        return;
      }

      if (result['success'] == true) {
        setState(() {
          _storeLogoPath = null;
        });

        _showMessage(
          result['message']?.toString() ??
              'Logo toko berhasil '
                  'dihapus.',
        );
      } else {
        _showMessage(
          result['message']?.toString() ??
              'Logo toko gagal '
                  'dihapus.',
          isError: true,
        );
      }
    } catch (error) {
      if (mounted) {
        _showMessage(
          'Gagal menghapus logo '
          'toko: $error',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingLogo = false;
        });
      }
    }
  }

  Future<void> _saveStoreSettings() async {
    if (_isSaving) {
      return;
    }

    final int? userId = context.read<AuthProvider>().userId;

    if (userId == null) {
      _showMessage(
        'ID pengguna tidak '
        'ditemukan.',
        isError: true,
      );

      return;
    }

    final String storeName = _storeNameController.text.trim();

    if (storeName.isEmpty) {
      _showMessage('Nama toko wajib diisi.', isError: true);

      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    try {
      final Map<String, dynamic> result = await ApiService()
          .updateStoreSettings(
            userId: userId,
            storeName: storeName,
            phone: _phoneController.text,
            address: _addressController.text,
            description: _descriptionController.text,
            isStoreOpen: _isStoreOpen,
          );

      if (!mounted) {
        return;
      }

      if (result['success'] != true) {
        _showMessage(
          result['message']?.toString() ??
              'Pengaturan toko gagal '
                  'disimpan.',
          isError: true,
        );

        return;
      }

      final dynamic rawStore = result['store'];

      if (rawStore is Map) {
        setState(() {
          _applyStoreData(Map<String, dynamic>.from(rawStore));
        });
      } else {
        await _loadStoreData(showLoading: false);
      }

      if (mounted) {
        _showMessage(
          result['message']?.toString() ??
              'Pengaturan toko berhasil '
                  'disimpan.',
        );
      }
    } catch (error) {
      if (mounted) {
        _showMessage(
          'Gagal menyimpan pengaturan '
          'toko: $error',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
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
        backgroundColor: isError ? Colors.red : sellerGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildStoreLogo() {
    final String? logoUrl = ApiService.getStoreLogoUrl(_storeLogoPath);

    return GestureDetector(
      onTap: _isUploadingLogo ? null : _showLogoOptions,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Container(
            width: 100,
            height: 100,
            decoration: const BoxDecoration(
              color: sellerLightGreen,
              shape: BoxShape.circle,
            ),
            child: ClipOval(
              child: logoUrl != null && logoUrl.isNotEmpty
                  ? Image.network(
                      logoUrl,
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                      errorBuilder:
                          (
                            BuildContext context,
                            Object error,
                            StackTrace? stackTrace,
                          ) {
                            return const Icon(
                              Icons.storefront,
                              size: 50,
                              color: sellerGreen,
                            );
                          },
                    )
                  : const Icon(Icons.storefront, size: 50, color: sellerGreen),
            ),
          ),
          if (_isUploadingLogo)
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black38,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: sellerGreen,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(
                Icons.camera_alt,
                size: 16,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
      prefixIcon: Icon(icon, color: sellerGreen),
      filled: true,
      fillColor: const Color(0xFFF4F5F0),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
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
        borderSide: const BorderSide(color: sellerGreen, width: 1.5),
      ),
    );
  }

  Widget _buildMultilineField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required double height,
  }) {
    return Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F5F0),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, color: sellerGreen, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              expands: true,
              minLines: null,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              textAlignVertical: TextAlignVertical.top,
              cursorColor: sellerGreen,
              style: const TextStyle(
                fontSize: 14,
                height: 1.35,
                color: Color(0xFF2D2D2D),
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
                isCollapsed: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: sellerBackground,
      appBar: AppBar(
        backgroundColor: sellerGreen,
        foregroundColor: Colors.white,
        title: const Text(
          'Pengaturan Toko',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ),
      body: _isLoadingStore
          ? const Center(child: CircularProgressIndicator(color: sellerGreen))
          : RefreshIndicator(
              color: sellerGreen,
              onRefresh: () => _loadStoreData(showLoading: false),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: <Widget>[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        children: <Widget>[
                          _buildStoreLogo(),
                          const SizedBox(height: 16),
                          const Text(
                            'Logo Toko',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Ketuk logo untuk '
                            'mengganti',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _SettingsCard(
                      title: 'Informasi Toko',
                      child: Column(
                        children: <Widget>[
                          TextField(
                            controller: _storeNameController,
                            textInputAction: TextInputAction.next,
                            decoration: _inputDecoration(
                              hint: 'Nama Toko',
                              icon: Icons.store_outlined,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            decoration: _inputDecoration(
                              hint: 'Nomor Telepon',
                              icon: Icons.phone_outlined,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _buildMultilineField(
                            controller: _addressController,
                            hint: 'Alamat Toko',
                            icon: Icons.location_on_outlined,
                            height: 105,
                          ),
                          const SizedBox(height: 14),
                          _buildMultilineField(
                            controller: _descriptionController,
                            hint: 'Deskripsi Toko',
                            icon: Icons.description_outlined,
                            height: 125,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _SettingsCard(
                      title: 'Status Toko',
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: sellerGreen,
                        title: const Text(
                          'Toko Dibuka',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          _isStoreOpen
                              ? 'Pembeli dapat '
                                    'melihat dan '
                                    'membeli produk'
                              : 'Toko sementara '
                                    'tidak menerima '
                                    'pesanan',
                        ),
                        value: _isStoreOpen,
                        onChanged: (bool value) {
                          setState(() {
                            _isStoreOpen = value;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveStoreSettings,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 19,
                                height: 19,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.save_outlined,
                                color: Colors.white,
                              ),
                        label: Text(
                          _isSaving ? 'Menyimpan...' : 'Simpan Pengaturan',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: sellerGreen,
                          disabledBackgroundColor: Colors.grey,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SettingsCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
