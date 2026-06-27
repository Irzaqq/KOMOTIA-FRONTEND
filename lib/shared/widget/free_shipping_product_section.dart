import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:komotia/shared/provider/barang_provider.dart';
import 'package:komotia/shared/widget/product_card.dart';

class FreeShippingProductsSection extends StatefulWidget {
  final VoidCallback onSeeAll;

  const FreeShippingProductsSection({super.key, required this.onSeeAll});

  @override
  State<FreeShippingProductsSection> createState() =>
      _FreeShippingProductsSectionState();
}

class _FreeShippingProductsSectionState
    extends State<FreeShippingProductsSection> {
  static const Color primaryGreen = Color(0xFF4B5320);

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final BarangProvider provider = context.read<BarangProvider>();

      if (provider.listBarang.isEmpty) {
        provider.fetchBarang();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(Icons.local_shipping, color: primaryGreen),
                SizedBox(width: 8),
                Text(
                  'Gratis Ongkir',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D2D2D),
                  ),
                ),
              ],
            ),

            InkWell(
              onTap: widget.onSeeAll,
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Lihat Semua',
                      style: TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    SizedBox(width: 3),
                    Icon(Icons.chevron_right, size: 17, color: Colors.blue),
                  ],
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        Consumer<BarangProvider>(
          builder:
              (BuildContext context, BarangProvider provider, Widget? child) {
                if (provider.isLoading && provider.listBarang.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(color: primaryGreen),
                    ),
                  );
                }

                if (provider.listBarang.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text(
                      'Belum ada produk gratis ongkir saat ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  child: Row(
                    children: provider.listBarang.map((barang) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 16),
                        child: ProductCard(barang: barang),
                      );
                    }).toList(),
                  ),
                );
              },
        ),
      ],
    );
  }
}
