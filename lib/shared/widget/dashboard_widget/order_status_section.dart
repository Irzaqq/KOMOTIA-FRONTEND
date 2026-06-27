import 'package:flutter/material.dart';

import 'package:komotia/features/auth/presentation/pages/dashboard_feature_pages.dart';

class OrderStatusSection extends StatelessWidget {
  final int countDikemas;
  final int countDikirim;
  final int countSelesai;

  const OrderStatusSection({
    super.key,
    required this.countDikemas,
    required this.countDikirim,
    required this.countSelesai,
  });

  static const Color primaryGreen = Color(0xFF4B5320);

  void _openTransactionHistory({
    required BuildContext context,
    required String title,
    required List<String> statuses,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (BuildContext context) {
          return TransactionHistoryPage(
            title: title,
            initialStatuses: statuses,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Status',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D2D2D),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _OrderStatusItem(
                  icon: Icons.inventory_2_outlined,
                  label: 'Dikemas',
                  count: countDikemas,
                  onTap: () {
                    _openTransactionHistory(
                      context: context,
                      title: 'Pesanan Dikemas',
                      statuses: const ['pending', 'dibayar', 'dikemas'],
                    );
                  },
                ),
              ),
              _buildConnector(),
              Expanded(
                child: _OrderStatusItem(
                  icon: Icons.local_shipping_outlined,
                  label: 'Dikirim',
                  count: countDikirim,
                  onTap: () {
                    _openTransactionHistory(
                      context: context,
                      title: 'Pesanan Dikirim',
                      statuses: const ['dikirim'],
                    );
                  },
                ),
              ),
              _buildConnector(),
              Expanded(
                child: _OrderStatusItem(
                  icon: Icons.check_circle,
                  label: 'Selesai',
                  count: countSelesai,
                  onTap: () {
                    _openTransactionHistory(
                      context: context,
                      title: 'Pesanan Selesai',
                      statuses: const ['selesai'],
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConnector() {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 25),
        color: const Color(0xFFE2E2E2),
      ),
    );
  }
}

class _OrderStatusItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final VoidCallback onTap;

  const _OrderStatusItem({
    required this.icon,
    required this.label,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8E8E8),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: Colors.grey.shade700, size: 21),
                  ),
                  if (count > 0)
                    Positioned(
                      right: -7,
                      top: -7,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 20,
                          minHeight: 20,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: const BoxDecoration(
                          color: Color(0xFF4B5320),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          count > 99 ? '99+' : count.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2D2D2D),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
