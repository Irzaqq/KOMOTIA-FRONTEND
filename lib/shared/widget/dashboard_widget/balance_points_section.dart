import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:komotia/features/auth/presentation/pages/topup_page.dart';
import 'package:komotia/shared/provider/auth_provider.dart';
import 'package:komotia/shared/service/wallet_service.dart';

class BalancePointsSection extends StatefulWidget {
  const BalancePointsSection({super.key});

  @override
  State<BalancePointsSection> createState() => _BalancePointsSectionState();
}

class _BalancePointsSectionState extends State<BalancePointsSection> {
  static const Color primaryGreen = Color(0xFF4B5320);

  final WalletService _walletService = WalletService();

  double _balance = 0;

  bool _isLoading = true;
  bool _isVisible = true;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBalance();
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

  Future<void> _loadBalance() async {
    final int? userId = context.read<AuthProvider>().userId;

    if (userId == null) {
      if (mounted) {
        setState(() {
          _balance = 0;
          _isLoading = false;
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
      _balance = _toDouble(wallet['saldo']);

      _isLoading = false;
    });
  }

  Future<void> _openTopUp() async {
    final bool? success = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (BuildContext context) {
          return const TopUpPage();
        },
      ),
    );

    if (success == true && mounted) {
      setState(() {
        _isLoading = true;
      });

      await _loadBalance();
    }
  }

  Future<void> _showHistory() async {
    final int? userId = context.read<AuthProvider>().userId;

    if (userId == null) {
      return;
    }

    final Map<String, dynamic> result = await _walletService.getHistory(userId);

    final dynamic rawHistory = result['history'];

    final List<Map<String, dynamic>> history = rawHistory is List
        ? List<Map<String, dynamic>>.from(rawHistory)
        : <Map<String, dynamic>>[];

    if (!mounted) {
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * 0.65,
            child: Column(
              children: <Widget>[
                const SizedBox(height: 12),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.history, color: primaryGreen),
                      SizedBox(width: 10),
                      Text(
                        'Riwayat Saldo Komotia',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: history.isEmpty
                      ? const Center(
                          child: Text(
                            'Belum ada riwayat saldo.',
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                          itemCount: history.length,
                          separatorBuilder: (BuildContext context, int index) {
                            return const Divider();
                          },
                          itemBuilder: (BuildContext context, int index) {
                            final item = history[index];

                            final String type = item['jenis']?.toString() ?? '';

                            final bool credit =
                                type == 'topup' || type == 'refund';

                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: credit
                                    ? Colors.green.shade50
                                    : Colors.red.shade50,
                                child: Icon(
                                  credit
                                      ? Icons.add
                                      : Icons.shopping_cart_outlined,
                                  color: credit ? Colors.green : Colors.red,
                                ),
                              ),
                              title: Text(
                                item['keterangan']?.toString() ?? type,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                'Saldo akhir: '
                                '${_formatRupiah(item['saldo_setelah'])}',
                              ),
                              trailing: Text(
                                '${credit ? '+' : '-'}'
                                '${_formatRupiah(item['jumlah'])}',
                                style: TextStyle(
                                  color: credit ? Colors.green : Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[Color(0xFF5A6B2F), Color(0xFF4B5320)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: primaryGreen.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.account_balance_wallet,
                  size: 20,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Saldo Komotia',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70,
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  setState(() {
                    _isVisible = !_isVisible;
                  });
                },
                icon: Icon(
                  _isVisible ? Icons.visibility : Icons.visibility_off,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _isLoading
              ? const SizedBox(
                  height: 34,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    ),
                  ),
                )
              : Text(
                  _isVisible ? _formatRupiah(_balance) : 'Rp •••••••',
                  style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
          const SizedBox(height: 20),
          Row(
            children: <Widget>[
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _openTopUp,
                  icon: const Icon(Icons.add_circle, size: 18),
                  label: const Text(
                    'Top Up',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: primaryGreen,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _showHistory,
                  icon: const Icon(Icons.history, size: 18),
                  label: const Text(
                    'Riwayat',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.45),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
