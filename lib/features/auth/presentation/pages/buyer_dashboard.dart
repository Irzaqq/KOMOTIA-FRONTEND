import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:komotia/features/auth/presentation/pages/buyer_orders_page.dart';
import 'package:komotia/features/auth/presentation/pages/login_page.dart';
import 'package:komotia/features/auth/presentation/pages/register_page.dart';
import 'package:komotia/shared/provider/auth_provider.dart';
import 'package:komotia/shared/service/api_service.dart';
import 'package:komotia/shared/widget/dashboard_widget/balance_points_section.dart';
import 'package:komotia/shared/widget/dashboard_widget/dashboard_header.dart';
import 'package:komotia/shared/widget/dashboard_widget/order_status_section.dart';
import 'package:komotia/shared/widget/dashboard_widget/quick_links_section.dart';

class BuyerDashboardPage
    extends StatefulWidget {
  const BuyerDashboardPage({
    super.key,
  });

  @override
  State<BuyerDashboardPage>
      createState() =>
          _BuyerDashboardPageState();
}

class _BuyerDashboardPageState
    extends State<BuyerDashboardPage> {
  static const Color primaryGreen =
      Color(0xFF4B5320);

  bool _isLoading = true;
  bool _isUploadingPhoto = false;

  int _countDikemas = 0;
  int _countDikirim = 0;
  int _countSelesai = 0;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance
        .addPostFrameCallback((_) {
      _loadDashboardData();
    });
  }

  Future<void> _loadDashboardData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final AuthProvider auth =
          context.read<AuthProvider>();

      if (!auth.isLoggedIn ||
          auth.userId == null) {
        return;
      }

      final List<dynamic> transactions =
          await ApiService()
              .getTransactionsByUser(
        auth.userId!,
      );

      int dikemas = 0;
      int dikirim = 0;
      int selesai = 0;

      for (
        final dynamic transaction
        in transactions
      ) {
        if (transaction is! Map) {
          continue;
        }

        final String status =
            transaction['status']
                    ?.toString()
                    .trim()
                    .toLowerCase() ??
                'pending';

        if (status == 'pending' ||
            status == 'dibayar' ||
            status == 'diproses' ||
            status == 'dikemas') {
          dikemas++;
        } else if (
            status == 'dikirim') {
          dikirim++;
        } else if (
            status == 'selesai') {
          selesai++;
        }
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _countDikemas = dikemas;
        _countDikirim = dikirim;
        _countSelesai = selesai;
      });
    } catch (error) {
      debugPrint(
        'Gagal memuat dashboard '
        'pembeli: $error',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openBuyerOrders() async {
    final int initialIndex =
        _countDikirim > 0 ? 1 : 0;

    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (
          BuildContext context,
        ) {
          return BuyerOrdersPage(
            initialIndex:
                initialIndex,
          );
        },
      ),
    );

    if (!mounted) {
      return;
    }

    await _loadDashboardData();
  }

  Future<void>
      _showPhotoSourceOptions() async {
    if (_isUploadingPhoto) {
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor:
          Colors.white,
      shape:
          const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (
        BuildContext
            bottomSheetContext,
      ) {
        return SafeArea(
          child: Padding(
            padding:
                const EdgeInsets.fromLTRB(
              20,
              12,
              20,
              24,
            ),
            child: Column(
              mainAxisSize:
                  MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 42,
                  height: 4,
                  decoration:
                      BoxDecoration(
                    color: Colors
                        .grey.shade300,
                    borderRadius:
                        BorderRadius
                            .circular(
                      10,
                    ),
                  ),
                ),
                const SizedBox(
                  height: 20,
                ),
                const Text(
                  'Ganti Foto Profil',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight:
                        FontWeight.bold,
                    color:
                        Color(0xFF2D2D2D),
                  ),
                ),
                const SizedBox(
                  height: 6,
                ),
                Text(
                  'Pilih sumber foto yang '
                  'ingin digunakan',
                  textAlign:
                      TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors
                        .grey.shade600,
                  ),
                ),
                const SizedBox(
                  height: 20,
                ),
                ListTile(
                  contentPadding:
                      EdgeInsets.zero,
                  leading: Container(
                    width: 46,
                    height: 46,
                    decoration:
                        const BoxDecoration(
                      color:
                          Color(0xFFE5F0D3),
                      shape:
                          BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons
                          .camera_alt_outlined,
                      color:
                          primaryGreen,
                    ),
                  ),
                  title: const Text(
                    'Ambil dari Kamera',
                    style: TextStyle(
                      fontWeight:
                          FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Ambil foto baru '
                    'menggunakan kamera',
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                  ),
                  onTap: () async {
                    Navigator.pop(
                      bottomSheetContext,
                    );

                    await _pickAndUploadProfilePhoto(
                      ImageSource.camera,
                    );
                  },
                ),
                const Divider(),
                ListTile(
                  contentPadding:
                      EdgeInsets.zero,
                  leading: Container(
                    width: 46,
                    height: 46,
                    decoration:
                        const BoxDecoration(
                      color:
                          Color(0xFFE5F0D3),
                      shape:
                          BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons
                          .photo_library_outlined,
                      color:
                          primaryGreen,
                    ),
                  ),
                  title: const Text(
                    'Pilih dari Galeri',
                    style: TextStyle(
                      fontWeight:
                          FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Pilih foto yang sudah '
                    'ada di album',
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                  ),
                  onTap: () async {
                    Navigator.pop(
                      bottomSheetContext,
                    );

                    await _pickAndUploadProfilePhoto(
                      ImageSource.gallery,
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void>
      _pickAndUploadProfilePhoto(
    ImageSource source,
  ) async {
    final AuthProvider auth =
        context.read<AuthProvider>();

    final int? userId =
        auth.userId;

    if (userId == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'ID pengguna tidak ditemukan. '
            'Silakan logout dan login kembali.',
          ),
          backgroundColor:
              Colors.red,
        ),
      );

      return;
    }

    try {
      final XFile? selectedImage =
          await ImagePicker()
              .pickImage(
        source: source,
        preferredCameraDevice:
            CameraDevice.front,
        imageQuality: 85,
        maxWidth: 1200,
        maxHeight: 1200,
      );

      if (selectedImage == null ||
          !mounted) {
        return;
      }

      setState(() {
        _isUploadingPhoto = true;
      });

      final Map<String, dynamic>
          result =
          await ApiService()
              .uploadProfilePhoto(
        userId: userId,
        image: selectedImage,
      );

      if (!mounted) {
        return;
      }

      if (result['success'] == true) {
        final String? fotoProfil =
            result['fotoProfil']
                ?.toString();

        final String? fotoUrl =
            result['fotoUrl']
                ?.toString();

        final String? savedPhoto =
            fotoProfil != null &&
                    fotoProfil
                        .trim()
                        .isNotEmpty
                ? fotoProfil
                : fotoUrl;

        if (savedPhoto != null &&
            savedPhoto
                .trim()
                .isNotEmpty) {
          await auth.updateFotoProfil(
            savedPhoto,
          );
        }

        if (!mounted) {
          return;
        }

        ScaffoldMessenger.of(context)
            .showSnackBar(
          const SnackBar(
            content: Text(
              'Foto profil berhasil '
              'diperbarui.',
            ),
            backgroundColor:
                primaryGreen,
          ),
        );
      } else {
        final String message =
            result['message']
                    ?.toString() ??
                'Foto profil gagal '
                    'diunggah.';

        ScaffoldMessenger.of(context)
            .showSnackBar(
          SnackBar(
            content:
                Text(message),
            backgroundColor:
                Colors.red,
          ),
        );
      }
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Gagal mengambil atau '
            'mengunggah foto: $error',
          ),
          backgroundColor:
              Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingPhoto = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth =
        context.watch<AuthProvider>();

    if (!auth.isLoggedIn) {
      return _buildLoginRequiredView(
        context,
      );
    }

    final String username =
        auth.username ?? 'Tamu';

    if (_isLoading) {
      return const Center(
        child:
            CircularProgressIndicator(
          color: primaryGreen,
        ),
      );
    }

    return RefreshIndicator(
      color: primaryGreen,
      onRefresh:
          _loadDashboardData,
      child:
          SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding:
              const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: <Widget>[
              DashboardHeader(
                username: username,
                photoUrl:
                    ApiService
                        .getProfileImageUrl(
                  auth.fotoProfil,
                ),
                isUploading:
                    _isUploadingPhoto,
                onPhotoTap:
                    _showPhotoSourceOptions,
              ),
              const SizedBox(
                height: 24,
              ),
              const BalancePointsSection(),
              const SizedBox(
                height: 24,
              ),
              OrderStatusSection(
                countDikemas:
                    _countDikemas,
                countDikirim:
                    _countDikirim,
                countSelesai:
                    _countSelesai,
              ),
              const SizedBox(
                height: 12,
              ),
              SizedBox(
                width: double.infinity,
                height: 48,
                child:
                    OutlinedButton.icon(
                  onPressed:
                      _openBuyerOrders,
                  icon: const Icon(
                    Icons
                        .receipt_long_outlined,
                  ),
                  label: Text(
                    _countDikirim > 0
                        ? 'Lihat Pesanan Dikirim'
                        : 'Lihat Pesanan Saya',
                    style:
                        const TextStyle(
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                  style:
                      OutlinedButton
                          .styleFrom(
                    foregroundColor:
                        primaryGreen,
                    side:
                        const BorderSide(
                      color:
                          primaryGreen,
                    ),
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius
                              .circular(
                        12,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(
                height: 24,
              ),
              const QuickLinksSection(),
              const SizedBox(
                height: 32,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoginRequiredView(
    BuildContext context,
  ) {
    return Center(
      child:
          SingleChildScrollView(
        padding:
            const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: <Widget>[
            Container(
              width: 120,
              height: 120,
              decoration:
                  BoxDecoration(
                gradient:
                    LinearGradient(
                  colors: <Color>[
                    primaryGreen
                        .withValues(
                      alpha: 0.1,
                    ),
                    const Color(
                      0xFF6B8E23,
                    ).withValues(
                      alpha: 0.15,
                    ),
                  ],
                  begin:
                      Alignment.topLeft,
                  end: Alignment
                      .bottomRight,
                ),
                shape:
                    BoxShape.circle,
              ),
              child: const Icon(
                Icons
                    .lock_person_outlined,
                size: 56,
                color:
                    primaryGreen,
              ),
            ),
            const SizedBox(
              height: 28,
            ),
            const Text(
              'Masuk untuk Melanjutkan',
              textAlign:
                  TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight:
                    FontWeight.bold,
                color:
                    Color(0xFF2D2D2D),
              ),
            ),
            const SizedBox(
              height: 12,
            ),
            Text(
              'Silakan login terlebih dahulu '
              'untuk mengakses dashboard, '
              'melihat saldo, status pesanan, '
              'dan fitur lainnya.',
              textAlign:
                  TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color:
                    Colors.grey.shade600,
                height: 1.6,
              ),
            ),
            const SizedBox(
              height: 12,
            ),
            Container(
              padding:
                  const EdgeInsets.all(
                16,
              ),
              decoration:
                  BoxDecoration(
                color:
                    const Color(
                  0xFFE5F0D3,
                ).withValues(
                  alpha: 0.5,
                ),
                borderRadius:
                    BorderRadius.circular(
                  14,
                ),
              ),
              child: Column(
                children: <Widget>[
                  _buildFeatureRow(
                    Icons
                        .account_balance_wallet,
                    'Cek & top up saldo '
                    'Komotia',
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  _buildFeatureRow(
                    Icons.local_shipping,
                    'Lacak status pesanan '
                    'Anda',
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  _buildFeatureRow(
                    Icons.history,
                    'Lihat riwayat transaksi',
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  _buildFeatureRow(
                    Icons.favorite,
                    'Kelola wishlist produk',
                  ),
                ],
              ),
            ),
            const SizedBox(
              height: 32,
            ),
            SizedBox(
              width: double.infinity,
              height: 52,
              child:
                  ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<
                      void
                    >(
                      builder: (
                        BuildContext context,
                      ) {
                        return const LoginPage();
                      },
                    ),
                  );
                },
                icon: const Icon(
                  Icons.login,
                  color: Colors.white,
                  size: 20,
                ),
                label: const Text(
                  'Masuk Sekarang',
                  style: TextStyle(
                    color:
                        Colors.white,
                    fontSize: 16,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
                style:
                    ElevatedButton
                        .styleFrom(
                  backgroundColor:
                      primaryGreen,
                  shape:
                      RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius
                            .circular(
                      14,
                    ),
                  ),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(
              height: 12,
            ),
            Row(
              mainAxisAlignment:
                  MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  'Belum punya akun? ',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors
                        .grey.shade600,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<
                        void
                      >(
                        builder: (
                          BuildContext context,
                        ) {
                          return const RegisterPage();
                        },
                      ),
                    );
                  },
                  child: const Text(
                    'Daftar Sekarang',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          FontWeight.bold,
                      color:
                          primaryGreen,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureRow(
    IconData icon,
    String text,
  ) {
    return Row(
      children: <Widget>[
        Icon(
          icon,
          size: 18,
          color: primaryGreen,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style:
                const TextStyle(
              fontSize: 13,
              fontWeight:
                  FontWeight.w500,
              color:
                  Color(0xFF3D3D3D),
            ),
          ),
        ),
      ],
    );
  }
}
