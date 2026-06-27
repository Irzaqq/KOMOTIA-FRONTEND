import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:komotia/features/auth/presentation/pages/my_products_page.dart';
import 'package:komotia/features/auth/presentation/pages/seller_feature_pages.dart';
import 'package:komotia/features/auth/presentation/pages/seller_orders_page.dart';
import 'package:komotia/features/auth/presentation/pages/seller_report_page.dart';
import 'package:komotia/features/auth/presentation/pages/seller_wallet_page.dart';
import 'package:komotia/shared/provider/auth_provider.dart';
import 'package:komotia/shared/service/api_service.dart';

class SellerDashboardPage extends StatefulWidget {
  const SellerDashboardPage({super.key});

  @override
  State<SellerDashboardPage> createState() => _SellerDashboardPageState();
}

class _SellerDashboardPageState extends State<SellerDashboardPage> {
  static const Color primaryGreen = Color(0xFF4B5320);

  static const Color backgroundColor = Color(0xFFF9F9F6);

  String? _storeLogoPath;
  String? _storeName;

  bool _isLoadingStore = true;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadStoreInformation();
    });
  }

  Future<void> _loadStoreInformation() async {
    final int? userId = context.read<AuthProvider>().userId;

    if (userId == null) {
      if (mounted) {
        setState(() {
          _isLoadingStore = false;
        });
      }

      return;
    }

    try {
      final Map<String, dynamic>? user = await ApiService().getUserById(userId);

      if (!mounted) {
        return;
      }

      setState(() {
        _storeLogoPath = user?['logo_toko']?.toString();

        _storeName = user?['nama_toko']?.toString();

        _isLoadingStore = false;
      });
    } catch (error) {
      debugPrint(
        'Gagal memuat informasi toko: '
        '$error',
      );

      if (mounted) {
        setState(() {
          _isLoadingStore = false;
        });
      }
    }
  }

  Widget _buildStoreLogo() {
    final String? logoUrl = ApiService.getStoreLogoUrl(_storeLogoPath);

    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: ClipOval(
        child: _isLoadingStore
            ? const Padding(
                padding: EdgeInsets.all(15),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : logoUrl != null
            ? Image.network(
                logoUrl,
                fit: BoxFit.cover,
                loadingBuilder:
                    (
                      BuildContext context,
                      Widget child,
                      ImageChunkEvent? progress,
                    ) {
                      if (progress == null) {
                        return child;
                      }

                      return const Padding(
                        padding: EdgeInsets.all(15),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      );
                    },
                errorBuilder:
                    (
                      BuildContext context,
                      Object error,
                      StackTrace? stackTrace,
                    ) {
                      return const Icon(
                        Icons.storefront,
                        color: Colors.white,
                        size: 28,
                      );
                    },
              )
            : const Icon(Icons.storefront, color: Colors.white, size: 28),
      ),
    );
  }

  Future<void> _openPage(Widget page) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return page;
        },
      ),
    );

    if (mounted) {
      await _loadStoreInformation();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();

    final String username = auth.username ?? 'Penjual';

    final String welcomeName =
        _storeName != null && _storeName!.trim().isNotEmpty
        ? _storeName!
        : username;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        title: const Text(
          'Dashboard Penjual',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
      ),
      body: RefreshIndicator(
        color: primaryGreen,
        onRefresh: _loadStoreInformation,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: primaryGreen,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: primaryGreen.withValues(alpha: 0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: <Widget>[
                    _buildStoreLogo(),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Halo, '
                            '$welcomeName!',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Kelola produk, pembayaran, '
                            'pesanan, dan laporan toko.',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Menu Penjual',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 15),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 1.15,
                children: <Widget>[
                  _buildMenuCard(
                    icon: Icons.inventory_2_outlined,
                    title: 'Produk Saya',
                    color: Colors.blue,
                    onTap: () {
                      _openPage(const MyProductsPage());
                    },
                  ),
                  _buildMenuCard(
                    icon: Icons.receipt_long_outlined,
                    title: 'Pesanan Masuk',
                    color: Colors.orange,
                    onTap: () {
                      _openPage(const SellerOrdersPage());
                    },
                  ),
                  _buildMenuCard(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'Saldo Penjualan',
                    color: Colors.green,
                    onTap: () {
                      _openPage(const SellerWalletPage());
                    },
                  ),
                  _buildMenuCard(
                    icon: Icons.bar_chart_outlined,
                    title: 'Laporan Penjualan',
                    color: Colors.teal,
                    onTap: () {
                      _openPage(const SellerReportPage());
                    },
                  ),
                  _buildMenuCard(
                    icon: Icons.storefront_outlined,
                    title: 'Pengaturan Toko',
                    color: Colors.purple,
                    onTap: () {
                      _openPage(const StoreSettingsPage());
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuCard({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 29),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: Color(0xFF4A4A4A),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
