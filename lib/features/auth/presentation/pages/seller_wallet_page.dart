import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:komotia/shared/provider/auth_provider.dart';
import 'package:komotia/shared/service/seller_balance_service.dart';

class SellerWalletPage extends StatefulWidget {
  const SellerWalletPage({super.key});

  @override
  State<SellerWalletPage> createState() => _SellerWalletPageState();
}

class _SellerWalletPageState extends State<SellerWalletPage> {
  static const Color primaryGreen = Color(0xFF4B5320);
  static const Color lightGreen = Color(0xFFE5F0D3);
  static const Color backgroundColor = Color(0xFFF2F3EC);

  final SellerBalanceService _service = SellerBalanceService();

  Map<String, dynamic> _summary = <String, dynamic>{};
  List<Map<String, dynamic>> _history = <Map<String, dynamic>>[];

  bool _isLoading = true;
  bool _isWithdrawing = false;
  bool _isBalanceVisible = true;

  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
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

  String _formatDate(dynamic value) {
    if (value == null) {
      return 'Transaksi selesai';
    }

    final DateTime? parsedDate = DateTime.tryParse(value.toString());

    if (parsedDate == null) {
      return 'Transaksi selesai';
    }

    final DateTime localDate = parsedDate.toLocal();

    String twoDigits(int number) {
      return number.toString().padLeft(2, '0');
    }

    return '${twoDigits(localDate.day)}/'
        '${twoDigits(localDate.month)}/'
        '${localDate.year} '
        '${twoDigits(localDate.hour)}:'
        '${twoDigits(localDate.minute)}';
  }

  Future<void> _loadData({bool showLoading = true}) async {
    final int? sellerId = context.read<AuthProvider>().userId;

    if (sellerId == null) {
      if (mounted) {
        setState(() {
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
      final List<Map<String, dynamic>> results =
          await Future.wait<Map<String, dynamic>>(
            <Future<Map<String, dynamic>>>[
              _service.getSummary(sellerId),
              _service.getHistory(sellerId),
            ],
          );

      if (!mounted) {
        return;
      }

      final Map<String, dynamic> summaryResult = results[0];
      final Map<String, dynamic> historyResult = results[1];

      if (summaryResult['success'] != true) {
        setState(() {
          _errorMessage =
              summaryResult['message']?.toString() ??
              'Saldo penjualan gagal dimuat.';
        });

        return;
      }

      final dynamic rawSummary = summaryResult['summary'];
      final dynamic rawHistory = historyResult['history'];

      final Map<String, dynamic> parsedSummary = rawSummary is Map
          ? Map<String, dynamic>.from(rawSummary)
          : <String, dynamic>{};

      final List<Map<String, dynamic>> parsedHistory = rawHistory is List
          ? rawHistory
                .whereType<Map>()
                .map(
                  (Map<dynamic, dynamic> item) =>
                      Map<String, dynamic>.from(item),
                )
                .toList()
          : <Map<String, dynamic>>[];

      setState(() {
        _summary = parsedSummary;
        _history = parsedHistory;

        if (historyResult['success'] == true) {
          _errorMessage = null;
        } else {
          _errorMessage =
              historyResult['message']?.toString() ??
              'Riwayat saldo gagal dimuat.';
        }
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = 'Gagal memuat saldo: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showWithdrawSheet() async {
    if (_isWithdrawing) {
      return;
    }

    final double availableBalance = _toDouble(_summary['saldo_tersedia']);

    if (availableBalance < 10000) {
      _showMessage(
        'Saldo minimal untuk ditarik adalah Rp 10.000.',
        isError: true,
      );

      return;
    }

    final _WithdrawRequest? request =
        await showModalBottomSheet<_WithdrawRequest>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          builder: (BuildContext bottomSheetContext) {
            return _WithdrawFormSheet(availableBalance: availableBalance);
          },
        );

    if (request == null || !mounted) {
      return;
    }

    final int? sellerId = context.read<AuthProvider>().userId;

    if (sellerId == null) {
      _showMessage('ID penjual tidak ditemukan.', isError: true);

      return;
    }

    setState(() {
      _isWithdrawing = true;
    });

    try {
      final Map<String, dynamic> result = await _service.withdraw(
        sellerId: sellerId,
        amount: request.amount,
        method: request.method,
        accountName: request.accountName,
        accountNumber: request.accountNumber,
      );

      if (!mounted) {
        return;
      }

      if (result['success'] != true) {
        _showMessage(
          result['message']?.toString() ?? 'Penarikan saldo gagal.',
          isError: true,
        );

        return;
      }

      _showMessage(
        result['message']?.toString() ?? 'Penarikan saldo berhasil.',
      );

      await _loadData(showLoading: false);
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage('Gagal menarik saldo: $error', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isWithdrawing = false;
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

  Widget _buildSummaryTile({
    required IconData icon,
    required String title,
    required dynamic value,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: lightGreen,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: primaryGreen, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            _formatRupiah(value),
            style: const TextStyle(
              color: primaryGreen,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryItem(Map<String, dynamic> item) {
    final String type = item['tipe']?.toString().toLowerCase() ?? 'penjualan';

    final String status = item['status']?.toString().toLowerCase() ?? '';

    final bool isSale = type == 'penjualan';
    final double amount = _toDouble(item['jumlah']);

    Color itemColor;

    if (isSale) {
      itemColor = Colors.green;
    } else if (status == 'ditolak') {
      itemColor = Colors.red;
    } else if (status == 'menunggu') {
      itemColor = Colors.orange;
    } else {
      itemColor = Colors.blue;
    }

    String statusLabel;

    switch (status) {
      case 'berhasil':
        statusLabel = 'Berhasil';
        break;

      case 'menunggu':
        statusLabel = 'Menunggu';
        break;

      case 'ditolak':
        statusLabel = 'Ditolak';
        break;

      case 'selesai':
        statusLabel = 'Selesai';
        break;

      default:
        statusLabel = status.isEmpty ? '-' : status;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: itemColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isSale
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: itemColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item['judul']?.toString() ?? 'Riwayat Saldo',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  item['keterangan']?.toString() ?? '-',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatDate(item['tanggal']),
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 10),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                '${isSale ? '+' : '-'}${_formatRupiah(amount)}',
                style: TextStyle(color: itemColor, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: itemColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: itemColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildErrorMessage() {
    if (_errorMessage == null) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.error_outline, color: Colors.red),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.red),
            ),
          ),
          IconButton(
            onPressed: () {
              _loadData();
            },
            icon: const Icon(Icons.refresh, color: Colors.red),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double availableBalance = _toDouble(_summary['saldo_tersedia']);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        title: const Text(
          'Saldo Penjualan',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: primaryGreen))
          : RefreshIndicator(
              color: primaryGreen,
              onRefresh: () {
                return _loadData(showLoading: false);
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  _buildErrorMessage(),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: primaryGreen,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: primaryGreen.withValues(alpha: 0.25),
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
                              onPressed: () {
                                setState(() {
                                  _isBalanceVisible = !_isBalanceVisible;
                                });
                              },
                              icon: Icon(
                                _isBalanceVisible
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text(
                          _isBalanceVisible
                              ? _formatRupiah(availableBalance)
                              : 'Rp •••••••',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'Saldo hasil penjualan yang dapat ditarik',
                          style: TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton.icon(
                            onPressed:
                                availableBalance >= 10000 && !_isWithdrawing
                                ? _showWithdrawSheet
                                : null,
                            icon: _isWithdrawing
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      color: primaryGreen,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.account_balance_outlined),
                            label: Text(
                              _isWithdrawing
                                  ? 'Memproses Penarikan...'
                                  : 'Tarik Saldo',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: primaryGreen,
                              disabledBackgroundColor: Colors.white54,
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
                  _buildSummaryTile(
                    icon: Icons.payments_outlined,
                    title: 'Total Penjualan',
                    value: _summary['total_penjualan'],
                  ),
                  const SizedBox(height: 10),
                  _buildSummaryTile(
                    icon: Icons.hourglass_top_outlined,
                    title: 'Saldo Tertahan',
                    value: _summary['saldo_tertahan'],
                  ),
                  const SizedBox(height: 10),
                  _buildSummaryTile(
                    icon: Icons.history,
                    title: 'Sudah Ditarik',
                    value: _summary['sudah_ditarik'],
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Riwayat Saldo',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  if (_history.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 42),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: <Widget>[
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 50,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Belum ada riwayat saldo',
                            style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ..._history.map((Map<String, dynamic> item) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _buildHistoryItem(item),
                      );
                    }),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }
}

class _WithdrawRequest {
  final double amount;
  final String method;
  final String accountName;
  final String accountNumber;

  const _WithdrawRequest({
    required this.amount,
    required this.method,
    required this.accountName,
    required this.accountNumber,
  });
}

class _WithdrawFormSheet extends StatefulWidget {
  final double availableBalance;

  const _WithdrawFormSheet({required this.availableBalance});

  @override
  State<_WithdrawFormSheet> createState() => _WithdrawFormSheetState();
}

class _WithdrawFormSheetState extends State<_WithdrawFormSheet> {
  static const Color primaryGreen = Color(0xFF4B5320);

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _amountController = TextEditingController();

  final TextEditingController _accountNameController = TextEditingController();

  final TextEditingController _accountNumberController =
      TextEditingController();

  String _selectedMethod = 'BCA';

  final List<String> _methods = <String>[
    'BCA',
    'BRI',
    'BNI',
    'MANDIRI',
    'DANA',
    'GOPAY',
    'OVO',
  ];

  @override
  void dispose() {
    _amountController.dispose();
    _accountNameController.dispose();
    _accountNumberController.dispose();
    super.dispose();
  }

  double? _parseAmount(String value) {
    final String normalized = value
        .replaceAll('.', '')
        .replaceAll(',', '')
        .replaceAll(' ', '')
        .trim();

    return double.tryParse(normalized);
  }

  String _formatRupiah(double value) {
    final String text = value.round().toString();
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

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: primaryGreen),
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
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
    );
  }

  void _submit() {
    final bool valid = _formKey.currentState?.validate() ?? false;

    if (!valid) {
      return;
    }

    final double? amount = _parseAmount(_amountController.text);

    if (amount == null) {
      return;
    }

    Navigator.of(context).pop(
      _WithdrawRequest(
        amount: amount,
        method: _selectedMethod,
        accountName: _accountNameController.text.trim(),
        accountNumber: _accountNumberController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Tarik Saldo',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Saldo tersedia: '
                    '${_formatRupiah(widget.availableBalance)}',
                    style: const TextStyle(
                      color: primaryGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: _inputDecoration(
                      label: 'Jumlah Penarikan',
                      icon: Icons.payments_outlined,
                    ),
                    validator: (String? value) {
                      final double? amount = _parseAmount(value ?? '');

                      if (amount == null || amount <= 0) {
                        return 'Jumlah penarikan wajib diisi';
                      }

                      if (amount < 10000) {
                        return 'Minimal penarikan Rp 10.000';
                      }

                      if (amount > widget.availableBalance) {
                        return 'Jumlah melebihi saldo tersedia';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedMethod,
                    isExpanded: true,
                    decoration: _inputDecoration(
                      label: 'Metode Penarikan',
                      icon: Icons.account_balance_outlined,
                    ),
                    items: _methods.map((String method) {
                      return DropdownMenuItem<String>(
                        value: method,
                        child: Text(method),
                      );
                    }).toList(),
                    onChanged: (String? value) {
                      if (value == null) {
                        return;
                      }

                      setState(() {
                        _selectedMethod = value;
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _accountNameController,
                    textInputAction: TextInputAction.next,
                    decoration: _inputDecoration(
                      label: 'Nama Pemilik Rekening',
                      icon: Icons.person_outline,
                    ),
                    validator: (String? value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Nama pemilik rekening wajib diisi';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _accountNumberController,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: _inputDecoration(
                      label: 'Nomor Rekening / Nomor HP',
                      icon: Icons.credit_card_outlined,
                    ),
                    validator: (String? value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Nomor rekening wajib diisi';
                      }

                      if (value.trim().length < 6) {
                        return 'Nomor rekening terlalu pendek';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _submit,
                      icon: const Icon(
                        Icons.account_balance_outlined,
                        color: Colors.white,
                      ),
                      label: const Text(
                        'Konfirmasi Penarikan',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
