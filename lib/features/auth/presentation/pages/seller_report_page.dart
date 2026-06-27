import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:komotia/shared/provider/auth_provider.dart';
import 'package:komotia/shared/service/api_service.dart';

class SellerReportPage extends StatefulWidget {
  const SellerReportPage({super.key});

  @override
  State<SellerReportPage> createState() => _SellerReportPageState();
}

class _SellerReportPageState extends State<SellerReportPage> {
  static const Color primaryGreen = Color(0xFF4B5320);
  static const Color backgroundColor = Color(0xFFF4F5F0);

  final ApiService _apiService = ApiService();

  List<Map<String, dynamic>> _allOrders = <Map<String, dynamic>>[];

  List<Map<String, dynamic>> _filteredOrders = <Map<String, dynamic>>[];

  late DateTime _startDate;
  late DateTime _endDate;

  String _selectedStatus = 'semua';

  bool _isLoading = true;
  String? _errorMessage;

  final List<Map<String, String>> _statusOptions = <Map<String, String>>[
    <String, String>{'value': 'semua', 'label': 'Semua Status'},
    <String, String>{'value': 'pending', 'label': 'Pesanan Baru'},
    <String, String>{'value': 'dibayar', 'label': 'Sudah Dibayar'},
    <String, String>{'value': 'diproses', 'label': 'Diproses'},
    <String, String>{'value': 'dikirim', 'label': 'Dikirim'},
    <String, String>{'value': 'selesai', 'label': 'Selesai'},
    <String, String>{'value': 'dibatalkan', 'label': 'Dibatalkan'},
  ];

  @override
  void initState() {
    super.initState();

    final DateTime now = DateTime.now();

    _startDate = DateTime(now.year, now.month, 1);

    _endDate = DateTime(now.year, now.month, now.day);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadReport();
    });
  }

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  int _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _normalizeStatus(dynamic value) {
    final String status = value?.toString().trim().toLowerCase() ?? '';

    return status.isEmpty ? 'pending' : status;
  }

  DateTime? _getOrderDate(Map<String, dynamic> order) {
    final dynamic rawDate =
        order['created_at'] ?? order['tanggal_transaksi'] ?? order['tanggal'];

    if (rawDate == null) {
      return null;
    }

    if (rawDate is DateTime) {
      return rawDate.toLocal();
    }

    final DateTime? parsedDate = DateTime.tryParse(rawDate.toString());

    return parsedDate?.toLocal();
  }

  String _twoDigits(int value) {
    return value.toString().padLeft(2, '0');
  }

  String _formatDate(DateTime value) {
    return '${_twoDigits(value.day)}/'
        '${_twoDigits(value.month)}/'
        '${value.year}';
  }

  String _formatDateTime(DateTime? value) {
    if (value == null) {
      return 'Tanggal tidak tersedia';
    }

    return '${_formatDate(value)} '
        '${_twoDigits(value.hour)}:'
        '${_twoDigits(value.minute)}';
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

  Future<void> _loadReport({bool showLoading = true}) async {
    final int? sellerId = context.read<AuthProvider>().userId;

    if (sellerId == null) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
        _errorMessage = 'ID penjual tidak ditemukan. Silakan login kembali.';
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
      final List<dynamic> rawOrders = await _apiService.getSellerOrders(
        sellerId,
      );

      final List<Map<String, dynamic>> orders = rawOrders
          .whereType<Map>()
          .map(
            (Map<dynamic, dynamic> order) => Map<String, dynamic>.from(order),
          )
          .toList();

      if (!mounted) {
        return;
      }

      setState(() {
        _allOrders = orders;
        _filteredOrders = _filterOrders();
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = 'Gagal mengambil laporan penjualan: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> _filterOrders() {
    final DateTime start = DateTime(
      _startDate.year,
      _startDate.month,
      _startDate.day,
    );

    final DateTime end = DateTime(
      _endDate.year,
      _endDate.month,
      _endDate.day,
      23,
      59,
      59,
    );

    final List<Map<String, dynamic>> result = _allOrders.where((
      Map<String, dynamic> order,
    ) {
      final DateTime? orderDate = _getOrderDate(order);

      if (orderDate == null) {
        return false;
      }

      final bool dateMatches =
          !orderDate.isBefore(start) && !orderDate.isAfter(end);

      final String status = _normalizeStatus(order['status']);

      final bool statusMatches =
          _selectedStatus == 'semua' || status == _selectedStatus;

      return dateMatches && statusMatches;
    }).toList();

    result.sort((Map<String, dynamic> first, Map<String, dynamic> second) {
      final DateTime firstDate =
          _getOrderDate(first) ?? DateTime.fromMillisecondsSinceEpoch(0);

      final DateTime secondDate =
          _getOrderDate(second) ?? DateTime.fromMillisecondsSinceEpoch(0);

      return secondDate.compareTo(firstDate);
    });

    return result;
  }

  void _applyFilter() {
    if (_endDate.isBefore(_startDate)) {
      _showMessage(
        'Tanggal akhir tidak boleh sebelum tanggal mulai.',
        isError: true,
      );

      return;
    }

    setState(() {
      _filteredOrders = _filterOrders();
    });
  }

  void _resetFilter() {
    final DateTime now = DateTime.now();

    setState(() {
      _startDate = DateTime(now.year, now.month, 1);

      _endDate = DateTime(now.year, now.month, now.day);

      _selectedStatus = 'semua';
    });

    _applyFilter();
  }

  Future<void> _pickStartDate() async {
    final DateTime? selectedDate = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      helpText: 'Pilih Tanggal Mulai',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );

    if (selectedDate == null || !mounted) {
      return;
    }

    setState(() {
      _startDate = selectedDate;

      if (_endDate.isBefore(_startDate)) {
        _endDate = selectedDate;
      }
    });
  }

  Future<void> _pickEndDate() async {
    final DateTime? selectedDate = await showDatePicker(
      context: context,
      initialDate: _endDate,
      firstDate: _startDate,
      lastDate: DateTime.now(),
      helpText: 'Pilih Tanggal Akhir',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );

    if (selectedDate == null || !mounted) {
      return;
    }

    setState(() {
      _endDate = selectedDate;
    });
  }

  int get _totalTransactions {
    return _filteredOrders.length;
  }

  int get _cancelledTransactions {
    return _filteredOrders.where((Map<String, dynamic> order) {
      return _normalizeStatus(order['status']) == 'dibatalkan';
    }).length;
  }

  double get _completedRevenue {
    double total = 0;

    for (final Map<String, dynamic> order in _filteredOrders) {
      if (_normalizeStatus(order['status']) == 'selesai') {
        total += _toDouble(order['total_penjual'] ?? order['total_harga']);
      }
    }

    return total;
  }

  double get _orderValue {
    double total = 0;

    for (final Map<String, dynamic> order in _filteredOrders) {
      if (_normalizeStatus(order['status']) != 'dibatalkan') {
        total += _toDouble(order['total_penjual'] ?? order['total_harga']);
      }
    }

    return total;
  }

  int get _productsSold {
    int total = 0;

    for (final Map<String, dynamic> order in _filteredOrders) {
      if (_normalizeStatus(order['status']) != 'selesai') {
        continue;
      }

      final dynamic rawItems = order['items'];

      if (rawItems is! List) {
        continue;
      }

      for (final dynamic rawItem in rawItems) {
        if (rawItem is Map) {
          total += _toInt(rawItem['jumlah']);
        }
      }
    }

    return total;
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
        return primaryGreen;
    }
  }

  List<Map<String, dynamic>> _getItems(Map<String, dynamic> order) {
    final dynamic rawItems = order['items'];

    if (rawItems is! List) {
      return <Map<String, dynamic>>[];
    }

    return rawItems
        .whereType<Map>()
        .map((Map<dynamic, dynamic> item) => Map<String, dynamic>.from(item))
        .toList();
  }

  String _productSummary(Map<String, dynamic> order) {
    final List<Map<String, dynamic>> items = _getItems(order);

    if (items.isEmpty) {
      return 'Produk tidak tersedia';
    }

    return items
        .map((Map<String, dynamic> item) {
          final String productName =
              item['nama_product']?.toString() ?? 'Produk';

          final int quantity = _toInt(item['jumlah']);

          return '$productName × $quantity';
        })
        .join(', ');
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

  Widget _buildDateField({
    required String label,
    required DateTime value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F5F0),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: <Widget>[
            const Icon(
              Icons.calendar_month_outlined,
              color: primaryGreen,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    label,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 9),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _formatDate(value),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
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

  Widget _buildFilterCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Row(
            children: <Widget>[
              Icon(Icons.filter_alt_outlined, color: primaryGreen),
              SizedBox(width: 8),
              Text(
                'Filter Laporan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: <Widget>[
              Expanded(
                child: _buildDateField(
                  label: 'Tanggal Mulai',
                  value: _startDate,
                  onTap: _pickStartDate,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildDateField(
                  label: 'Tanggal Akhir',
                  value: _endDate,
                  onTap: _pickEndDate,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F5F0),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedStatus,
                isExpanded: true,
                icon: const Icon(
                  Icons.keyboard_arrow_down,
                  color: primaryGreen,
                ),
                items: _statusOptions.map((Map<String, String> status) {
                  return DropdownMenuItem<String>(
                    value: status['value'],
                    child: Text(status['label']!),
                  );
                }).toList(),
                onChanged: (String? value) {
                  if (value == null) {
                    return;
                  }

                  setState(() {
                    _selectedStatus = value;
                  });
                },
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _resetFilter,
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('Reset'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryGreen,
                    side: const BorderSide(color: primaryGreen),
                    minimumSize: const Size.fromHeight(45),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _applyFilter,
                  icon: const Icon(Icons.search, color: Colors.white),
                  label: const Text(
                    'Terapkan',
                    style: TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryGreen,
                    minimumSize: const Size.fromHeight(45),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: <BoxShadow>[
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 7),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const Spacer(),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Color(0xFF2D2D2D),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildSummarySection() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.55,
      children: <Widget>[
        _buildSummaryCard(
          icon: Icons.receipt_long_outlined,
          title: 'Total Transaksi',
          value: '$_totalTransactions',
          color: Colors.blue,
        ),
        _buildSummaryCard(
          icon: Icons.payments_outlined,
          title: 'Omzet Selesai',
          value: _formatRupiah(_completedRevenue),
          color: Colors.green,
        ),
        _buildSummaryCard(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Nilai Pesanan',
          value: _formatRupiah(_orderValue),
          color: Colors.orange,
        ),
        _buildSummaryCard(
          icon: Icons.inventory_2_outlined,
          title: 'Produk Terjual',
          value: '$_productsSold produk',
          color: Colors.purple,
        ),
      ],
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final int transactionId = _toInt(order['id_transaction']);

    final String status = _normalizeStatus(order['status']);

    final Color statusColor = _statusColor(status);

    final String buyerName = order['nama_pembeli']?.toString() ?? 'Pembeli';

    final String paymentMethod =
        order['metode_pembayaran']?.toString().toUpperCase() ?? '-';

    final DateTime? orderDate = _getOrderDate(order);

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Transaksi #$transactionId',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _statusLabel(status),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            _formatDateTime(orderDate),
            style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
          ),
          const Divider(height: 22),
          _buildInformationRow(Icons.person_outline, 'Pembeli', buyerName),
          const SizedBox(height: 9),
          _buildInformationRow(
            Icons.inventory_2_outlined,
            'Produk',
            _productSummary(order),
          ),
          const SizedBox(height: 9),
          _buildInformationRow(
            Icons.payment_outlined,
            'Pembayaran',
            paymentMethod,
          ),
          const Divider(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'Pendapatan Toko',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
              Text(
                _formatRupiah(order['total_penjual'] ?? order['total_harga']),
                style: const TextStyle(
                  color: primaryGreen,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInformationRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 18, color: primaryGreen),
        const SizedBox(width: 9),
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 45, horizontal: 25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: <Widget>[
          const Icon(Icons.bar_chart_outlined, color: primaryGreen, size: 54),
          const SizedBox(height: 13),
          const Text(
            'Data laporan tidak ditemukan',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 7),
          Text(
            'Tidak ada transaksi pada periode '
            '${_formatDate(_startDate)} sampai '
            '${_formatDate(_endDate)}.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.error_outline, color: Colors.red, size: 58),
            const SizedBox(height: 14),
            Text(
              _errorMessage ?? 'Laporan gagal dimuat.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                _loadReport();
              },
              icon: const Icon(Icons.refresh, color: Colors.white),
              label: const Text(
                'Coba Lagi',
                style: TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(backgroundColor: primaryGreen),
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
        title: const Text(
          'Laporan Penjualan',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: primaryGreen))
          : _errorMessage != null
          ? _buildErrorState()
          : RefreshIndicator(
              color: primaryGreen,
              onRefresh: () {
                return _loadReport(showLoading: false);
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  _buildFilterCard(),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      const Text(
                        'Ringkasan Laporan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_cancelledTransactions > 0)
                        Text(
                          '$_cancelledTransactions dibatalkan',
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildSummarySection(),
                  const SizedBox(height: 22),
                  Text(
                    'Daftar Transaksi '
                    '(${_filteredOrders.length})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_filteredOrders.isEmpty)
                    _buildEmptyState()
                  else
                    ..._filteredOrders.map((Map<String, dynamic> order) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 11),
                        child: _buildOrderCard(order),
                      );
                    }),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }
}
