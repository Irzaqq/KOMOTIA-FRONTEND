import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:komotia/features/auth/presentation/pages/transaction_detail_page.dart';
import 'package:komotia/shared/provider/auth_provider.dart';
import 'package:komotia/shared/service/api_service.dart';

const Color dashboardGreen = Color(0xFF4B5320);
const Color dashboardBackground = Color(0xFFF2F3EC);

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  static const Color primaryGreen = Color(0xFF4B5320);

  bool _isLoading = true;
  List<_AppNotification> _notifications = [];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadNotifications();
    });
  }

  Future<void> _loadNotifications() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    final AuthProvider auth = context.read<AuthProvider>();

    if (auth.userId == null) {
      if (mounted) {
        setState(() {
          _notifications = [];
          _isLoading = false;
        });
      }

      return;
    }

    try {
      final ApiService apiService = ApiService();

      final List<dynamic> rawTransactions = await apiService
          .getTransactionsByUser(auth.userId!);

      final List<Map<String, dynamic>> transactions = rawTransactions
          .whereType<Map>()
          .map((dynamic item) => Map<String, dynamic>.from(item as Map))
          .toList();

      final List<_AppNotification> notifications = [];

      for (final Map<String, dynamic> transaction in transactions) {
        final int? idTransaction = _parseInt(transaction['id_transaction']);

        if (idTransaction == null) {
          continue;
        }

        final String status =
            transaction['status']?.toString().trim().toLowerCase() ?? '';

        final String paymentMethod =
            transaction['metode_pembayaran']?.toString().trim().toLowerCase() ??
            '';

        final DateTime transactionDate =
            _parseDate(transaction['tanggal_transaksi']) ??
            _parseDate(transaction['updated_at']) ??
            DateTime.now();

        // Notifikasi saat transaksi berhasil dibuat.
        notifications.add(
          _AppNotification(
            title: paymentMethod == 'cod'
                ? 'Pesanan COD berhasil dibuat'
                : 'Pesanan berhasil dibuat',
            message: paymentMethod == 'cod'
                ? 'Pesanan #TRX-$idTransaction berhasil dibuat. '
                      'Pembayaran dilakukan saat barang diterima.'
                : 'Pesanan #TRX-$idTransaction berhasil dibuat. '
                      'Selesaikan pembayaran agar pesanan dapat diproses.',
            date: transactionDate,
            icon: paymentMethod == 'cod'
                ? Icons.local_shipping_outlined
                : Icons.shopping_bag_outlined,
            color: primaryGreen,
            transaction: transaction,
          ),
        );

        final Map<String, dynamic>? payment = await apiService
            .getPaymentByTransaction(idTransaction);

        if (payment != null) {
          final String verificationStatus =
              payment['status_verifikasi']?.toString().trim().toLowerCase() ??
              '';

          final DateTime paymentDate =
              _parseDate(payment['tanggal_bayar']) ??
              _parseDate(payment['updated_at']) ??
              transactionDate;

          final String adminNote =
              payment['catatan_admin']?.toString().trim() ?? '';

          if (verificationStatus == 'menunggu') {
            notifications.add(
              _AppNotification(
                title: 'Bukti pembayaran berhasil dikirim',
                message:
                    'Bukti pembayaran pesanan #TRX-$idTransaction '
                    'sedang menunggu verifikasi admin.',
                date: paymentDate,
                icon: Icons.hourglass_top_outlined,
                color: Colors.orange,
                transaction: transaction,
              ),
            );
          } else if (verificationStatus == 'diterima') {
            notifications.add(
              _AppNotification(
                title: 'Pembayaran telah diterima',
                message:
                    'Pembayaran pesanan #TRX-$idTransaction '
                    'telah berhasil diverifikasi.',
                date: paymentDate,
                icon: Icons.verified_outlined,
                color: primaryGreen,
                transaction: transaction,
              ),
            );
          } else if (verificationStatus == 'ditolak') {
            notifications.add(
              _AppNotification(
                title: 'Bukti pembayaran ditolak',
                message: adminNote.isNotEmpty
                    ? 'Pembayaran pesanan #TRX-$idTransaction ditolak. '
                          'Catatan admin: $adminNote'
                    : 'Bukti pembayaran pesanan #TRX-$idTransaction '
                          'ditolak. Silakan periksa dan unggah kembali.',
                date: paymentDate,
                icon: Icons.cancel_outlined,
                color: Colors.red,
                transaction: transaction,
              ),
            );
          }
        }

        final DateTime statusDate =
            _parseDate(transaction['updated_at']) ?? transactionDate;

        // Notifikasi berdasarkan status terbaru pesanan.
        switch (status) {
          case 'dibayar':
            if (payment == null) {
              notifications.add(
                _AppNotification(
                  title: 'Pembayaran berhasil',
                  message:
                      'Pembayaran pesanan #TRX-$idTransaction '
                      'telah tercatat.',
                  date: statusDate,
                  icon: Icons.payment_outlined,
                  color: Colors.blue,
                  transaction: transaction,
                ),
              );
            }
            break;

          case 'dikemas':
            notifications.add(
              _AppNotification(
                title: 'Pesanan sedang dikemas',
                message:
                    'Pesanan #TRX-$idTransaction sedang disiapkan '
                    'oleh penjual.',
                date: statusDate,
                icon: Icons.inventory_2_outlined,
                color: Colors.indigo,
                transaction: transaction,
              ),
            );
            break;

          case 'dikirim':
            notifications.add(
              _AppNotification(
                title: 'Pesanan sedang dikirim',
                message:
                    'Pesanan #TRX-$idTransaction sedang dalam '
                    'perjalanan menuju alamat tujuan.',
                date: statusDate,
                icon: Icons.local_shipping_outlined,
                color: Colors.teal,
                transaction: transaction,
              ),
            );
            break;

          case 'selesai':
            notifications.add(
              _AppNotification(
                title: 'Pesanan telah selesai',
                message:
                    'Pesanan #TRX-$idTransaction telah diselesaikan. '
                    'Terima kasih telah menggunakan Komotia.',
                date: statusDate,
                icon: Icons.check_circle_outline,
                color: primaryGreen,
                transaction: transaction,
              ),
            );
            break;

          case 'dibatalkan':
            notifications.add(
              _AppNotification(
                title: 'Pesanan dibatalkan',
                message: 'Pesanan #TRX-$idTransaction telah dibatalkan.',
                date: statusDate,
                icon: Icons.cancel_outlined,
                color: Colors.red,
                transaction: transaction,
              ),
            );
            break;
        }
      }

      notifications.sort((_AppNotification first, _AppNotification second) {
        return second.date.compareTo(first.date);
      });

      if (!mounted) {
        return;
      }

      setState(() {
        _notifications = notifications;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat notifikasi: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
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

  DateTime? _parseDate(dynamic value) {
    if (value == null) {
      return null;
    }

    final String text = value.toString().trim();

    if (text.isEmpty || text.toLowerCase() == 'null') {
      return null;
    }

    return DateTime.tryParse(text);
  }

  String _formatNotificationTime(DateTime date) {
    final Duration difference = DateTime.now().difference(date);

    if (difference.isNegative || difference.inMinutes < 1) {
      return 'Baru saja';
    }

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} menit lalu';
    }

    if (difference.inHours < 24) {
      return '${difference.inHours} jam lalu';
    }

    if (difference.inDays < 7) {
      return '${difference.inDays} hari lalu';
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
      'Agu',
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

  void _openTransactionDetail(Map<String, dynamic> transaction) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (BuildContext context) {
          return TransactionDetailPage(
            transaction: Map<String, dynamic>.from(transaction),
          );
        },
      ),
    ).then((_) {
      _loadNotifications();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: dashboardBackground,
      appBar: _buildAppBar('Notifikasi'),
      body: RefreshIndicator(
        color: primaryGreen,
        onRefresh: _loadNotifications,
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: primaryGreen),
              )
            : _notifications.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(32),
                children: [
                  const SizedBox(height: 140),
                  Container(
                    width: 100,
                    height: 100,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE5F0D3),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_none,
                      color: primaryGreen,
                      size: 48,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Belum Ada Notifikasi',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Aktivitas pesanan dan pembayaran akan '
                    'ditampilkan di halaman ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600, height: 1.5),
                  ),
                ],
              )
            : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: _notifications.length,
                separatorBuilder: (BuildContext context, int index) {
                  return const SizedBox(height: 12);
                },
                itemBuilder: (BuildContext context, int index) {
                  final _AppNotification item = _notifications[index];

                  return Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        _openTransactionDetail(item.transaction);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: item.color.withValues(alpha: 0.13),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                item.icon,
                                color: item.color,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: Color(0xFF2D2D2D),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    item.message,
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.4,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _formatNotificationTime(item.date),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey.shade400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.chevron_right,
                              color: Colors.grey,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _AppNotification {
  final String title;
  final String message;
  final DateTime date;
  final IconData icon;
  final Color color;
  final Map<String, dynamic> transaction;

  const _AppNotification({
    required this.title,
    required this.message,
    required this.date,
    required this.icon,
    required this.color,
    required this.transaction,
  });
}

class TransactionHistoryPage extends StatefulWidget {
  final String title;
  final List<String>? initialStatuses;

  const TransactionHistoryPage({
    super.key,
    this.title = 'Riwayat Transaksi',
    this.initialStatuses,
  });

  @override
  State<TransactionHistoryPage> createState() => _TransactionHistoryPageState();
}

class _TransactionHistoryPageState extends State<TransactionHistoryPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _transactions = [];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTransactions();
    });
  }

  Future<void> _loadTransactions() async {
    final AuthProvider auth = context.read<AuthProvider>();

    if (auth.userId == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      return;
    }

    final List<dynamic> result = await ApiService().getTransactionsByUser(
      auth.userId!,
    );

    List<Map<String, dynamic>> transactions = result
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    final List<String>? requestedStatuses = widget.initialStatuses
        ?.map((String status) => status.trim().toLowerCase())
        .toList();

    if (requestedStatuses != null && requestedStatuses.isNotEmpty) {
      transactions = transactions.where((Map<String, dynamic> transaction) {
        final String status =
            transaction['status']?.toString().trim().toLowerCase() ?? '';

        return requestedStatuses.contains(status);
      }).toList();
    }

    transactions.sort((a, b) {
      final int idA = _parseInt(a['id_transaction']);
      final int idB = _parseInt(b['id_transaction']);

      return idB.compareTo(idA);
    });

    if (!mounted) {
      return;
    }

    setState(() {
      _transactions = transactions;
      _isLoading = false;
    });
  }

  int _parseInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double _parseDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatCurrency(dynamic value) {
    final String number = _parseDouble(value).toInt().toString();

    final String result = number.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );

    return 'Rp $result';
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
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
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'dibayar':
        return Colors.blue;
      case 'dikemas':
        return Colors.indigo;
      case 'dikirim':
        return Colors.teal;
      case 'selesai':
        return dashboardGreen;
      case 'dibatalkan':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: dashboardBackground,
      appBar: _buildAppBar(widget.title),
      body: RefreshIndicator(
        color: dashboardGreen,
        onRefresh: _loadTransactions,
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: dashboardGreen),
              )
            : _transactions.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 180),
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Center(
                    child: Text(
                      'Belum ada riwayat transaksi',
                      style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _transactions.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final Map<String, dynamic> transaction = _transactions[index];

                  final int id = _parseInt(transaction['id_transaction']);

                  final String status =
                      transaction['status']?.toString() ?? '-';

                  final Color color = _statusColor(status);

                  return Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TransactionDetailPage(
                              transaction: Map<String, dynamic>.from(
                                transaction,
                              ),
                            ),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.receipt_long_outlined,
                                color: color,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '#TRX-$id',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    _formatCurrency(transaction['total_harga']),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: dashboardGreen,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    _statusLabel(status),
                                    style: TextStyle(
                                      color: color,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Icon(
                                  Icons.chevron_right,
                                  color: Colors.grey,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class HelpCenterPage extends StatelessWidget {
  const HelpCenterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: dashboardBackground,
      appBar: _buildAppBar('Help Center'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _helpTile(
            'Bagaimana cara melakukan pemesanan?',
            'Pilih produk, tentukan jumlah, lalu tekan Beli Sekarang atau masukkan ke keranjang.',
          ),
          _helpTile(
            'Bagaimana cara mengunggah bukti pembayaran?',
            'Pilih metode pembayaran selain COD, kemudian pilih foto bukti pembayaran.',
          ),
          _helpTile(
            'Bagaimana cara melihat status pesanan?',
            'Buka menu Profil lalu pilih Riwayat atau bagian Status Pesanan.',
          ),
          _helpTile(
            'Bagaimana cara mengganti foto profil?',
            'Tekan foto profil, lalu pilih kamera atau galeri.',
          ),
        ],
      ),
    );
  }

  static Widget _helpTile(String question, String answer) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        iconColor: dashboardGreen,
        collapsedIconColor: dashboardGreen,
        title: Text(
          question,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              answer,
              style: const TextStyle(height: 1.5, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }
}

class PromoCodesPage extends StatelessWidget {
  const PromoCodesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final promos = [
      {
        'code': 'KOMOTIA10',
        'title': 'Diskon 10%',
        'description': 'Minimal transaksi Rp100.000',
      },
      {
        'code': 'GRATISONGKIR',
        'title': 'Gratis Ongkir',
        'description': 'Berlaku untuk produk pilihan',
      },
      {
        'code': 'PETANIMUDA',
        'title': 'Potongan Rp20.000',
        'description': 'Minimal transaksi Rp150.000',
      },
    ];

    return Scaffold(
      backgroundColor: dashboardBackground,
      appBar: _buildAppBar('Promo Codes'),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: promos.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final promo = promos[index];

          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5F0D3)),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFE5F0D3),
                  child: Icon(
                    Icons.local_offer_outlined,
                    color: dashboardGreen,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        promo['title'].toString(),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        promo['description'].toString(),
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Kode ${promo['code']} berhasil dipilih.',
                        ),
                        backgroundColor: dashboardGreen,
                      ),
                    );
                  },
                  child: Text(
                    promo['code'].toString(),
                    style: const TextStyle(
                      color: dashboardGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class FarmersJournalPage extends StatelessWidget {
  const FarmersJournalPage({super.key});

  static const Color primaryGreen = Color(0xFF4B5320);
  static const Color lightGreen = Color(0xFFE5F0D3);

  Future<void> _openLiterature(BuildContext context, String url) async {
    final Uri uri = Uri.parse(url);

    try {
      final bool opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Literatur tidak dapat dibuka.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (error) {
      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka literatur: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> journals = [
      {
        'title': 'Cara meningkatkan produktivitas pertanian',
        'description':
            'Praktik produksi tanaman berkelanjutan untuk meningkatkan hasil dan menjaga ekosistem.',
        'source': 'Food and Agriculture Organization (FAO)',
        'icon': Icons.eco_outlined,
        'url':
            'https://www.fao.org/agriculture/crops/thematic-sitemap/theme/spi/scpi-home/framework/sustainable-intensification-in-fao/en/',
      },
      {
        'title': 'Pemilihan pupuk yang tepat',
        'description':
            'Literatur mengenai efisiensi penggunaan pupuk agar memberikan manfaat optimal bagi tanaman.',
        'source': 'FAO Open Knowledge Repository',
        'icon': Icons.grass_outlined,
        'url': 'https://openknowledge.fao.org/handle/20.500.14283/aq349e',
      },
      {
        'title': 'Pengendalian hama ramah lingkungan',
        'description':
            'Pendekatan Integrated Pest Management untuk mengendalikan hama secara berkelanjutan.',
        'source': 'FAO Pest and Pesticide Management',
        'icon': Icons.pest_control_outlined,
        'url':
            'https://www.fao.org/pest-and-pesticide-management/ipm/integrated-pest-management/en/',
      },
    ];

    return Scaffold(
      backgroundColor: dashboardBackground,
      appBar: _buildAppBar("Farmer's Journal"),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: journals.length,
        separatorBuilder: (BuildContext context, int index) {
          return const SizedBox(height: 12);
        },
        itemBuilder: (BuildContext context, int index) {
          final Map<String, dynamic> journal = journals[index];

          return Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                _openLiterature(context, journal['url'].toString());
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: lightGreen,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        journal['icon'] as IconData,
                        color: primaryGreen,
                        size: 25,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            journal['title'].toString(),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Color(0xFF2D2D2D),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            journal['description'].toString(),
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.verified_outlined,
                                color: primaryGreen,
                                size: 14,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  journal['source'].toString(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: primaryGreen,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.open_in_new, color: Colors.grey, size: 19),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class SimpleFeaturePage extends StatelessWidget {
  final String title;
  final IconData icon;
  final String heading;
  final String description;

  const SimpleFeaturePage({
    super.key,
    required this.title,
    required this.icon,
    required this.heading,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: dashboardBackground,
      appBar: _buildAppBar(title),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: const BoxDecoration(
                  color: Color(0xFFE5F0D3),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 48, color: dashboardGreen),
              ),
              const SizedBox(height: 24),
              Text(
                heading,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                description,
                textAlign: TextAlign.center,
                style: TextStyle(height: 1.6, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

AppBar _buildAppBar(String title) {
  return AppBar(
    backgroundColor: dashboardGreen,
    foregroundColor: Colors.white,
    title: Text(
      title,
      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
    ),
  );
}
