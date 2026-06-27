import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:komotia/shared/provider/auth_provider.dart';
import 'package:komotia/shared/service/wallet_service.dart';

class TopUpPage extends StatefulWidget {
  const TopUpPage({super.key});

  @override
  State<TopUpPage> createState() => _TopUpPageState();
}

class _TopUpPageState extends State<TopUpPage> {
  static const Color primaryGreen = Color(0xFF4B5320);

  final WalletService _walletService = WalletService();

  final TextEditingController _amountController = TextEditingController();

  String _selectedPayment = 'bca';

  bool _isProcessing = false;

  final List<int> _presetAmounts = <int>[
    10000,
    20000,
    50000,
    100000,
    200000,
    500000,
  ];

  final List<Map<String, dynamic>> _paymentMethods = <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 'bca',
      'name': 'BCA',
      'image': 'assets/images/BCA.png',
    },
    <String, dynamic>{
      'id': 'bri',
      'name': 'BRI',
      'image': 'assets/images/BRI.png',
    },
    <String, dynamic>{
      'id': 'mandiri',
      'name': 'Mandiri',
      'image': 'assets/images/Mandiri.png',
    },
    <String, dynamic>{
      'id': 'gopay',
      'name': 'GoPay',
      'image': 'assets/images/GOPAY.png',
    },
    <String, dynamic>{
      'id': 'dana',
      'name': 'DANA',
      'image': 'assets/images/DANA.png',
    },
    <String, dynamic>{
      'id': 'qris',
      'name': 'QRIS',
      'image': 'assets/images/QRIS.png',
    },
  ];

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  int get _amount {
    final String normalized = _amountController.text.replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );

    return int.tryParse(normalized) ?? 0;
  }

  String _formatNumber(int value) {
    final String text = value.toString();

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

  String _formatRupiah(int value) {
    return 'Rp ${_formatNumber(value)}';
  }

  void _selectAmount(int value) {
    setState(() {
      _amountController.text = _formatNumber(value);
    });
  }

  Future<void> _processTopUp() async {
    if (_isProcessing) {
      return;
    }

    final int? userId = context.read<AuthProvider>().userId;

    if (userId == null) {
      _showMessage('ID pengguna tidak ditemukan.', isError: true);

      return;
    }

    if (_amount < 10000) {
      _showMessage('Minimal top up Rp 10.000.', isError: true);

      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      final Map<String, dynamic> result = await _walletService.topUp(
        userId: userId,
        amount: _amount.toDouble(),
        method: _selectedPayment,
      );

      if (!mounted) {
        return;
      }

      if (result['success'] != true) {
        _showMessage(
          result['message']?.toString() ?? 'Top up gagal.',
          isError: true,
        );

        return;
      }

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext dialogContext) {
          return AlertDialog(
            icon: const CircleAvatar(
              radius: 32,
              backgroundColor: Color(0xFFE5F0D3),
              child: Icon(Icons.check, color: primaryGreen, size: 34),
            ),
            title: const Text('Top Up Berhasil', textAlign: TextAlign.center),
            content: Text(
              '${_formatRupiah(_amount)} '
              'telah ditambahkan ke '
              'Saldo Komotia.',
              textAlign: TextAlign.center,
            ),
            actions: <Widget>[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryGreen,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Selesai'),
                ),
              ),
            ],
          );
        },
      );

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (error) {
      _showMessage('Top up gagal: $error', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F3EC),
      appBar: AppBar(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        title: const Text(
          'Top Up Saldo',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Nominal Top Up',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    onChanged: (_) {
                      setState(() {});
                    },
                    decoration: InputDecoration(
                      prefixText: 'Rp ',
                      hintText: '10000',
                      filled: true,
                      fillColor: const Color(0xFFF4F5F0),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _presetAmounts.map((int amount) {
                      return ChoiceChip(
                        label: Text(_formatRupiah(amount)),
                        selected: _amount == amount,
                        onSelected: (_) {
                          _selectAmount(amount);
                        },
                        selectedColor: const Color(0xFFE5F0D3),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Metode Pembayaran',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ..._paymentMethods.map((Map<String, dynamic> method) {
                    final String id = method['id'].toString();

                    final bool selected = _selectedPayment == id;

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      onTap: () {
                        setState(() {
                          _selectedPayment = id;
                        });
                      },
                      leading: Image.asset(
                        method['image'].toString(),
                        width: 40,
                        height: 40,
                      ),
                      title: Text(method['name'].toString()),
                      trailing: Icon(
                        selected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: primaryGreen,
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isProcessing ? null : _processTopUp,
                icon: _isProcessing
                    ? const SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.add_circle, color: Colors.white),
                label: Text(
                  _isProcessing
                      ? 'Memproses...'
                      : 'Top Up '
                            '${_formatRupiah(_amount)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryGreen,
                  disabledBackgroundColor: Colors.grey,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
