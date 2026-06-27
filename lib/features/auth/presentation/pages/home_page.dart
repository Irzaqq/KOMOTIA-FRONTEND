import 'package:flutter/material.dart';

import 'package:komotia/features/auth/presentation/pages/buyer_dashboard.dart';
import 'package:komotia/features/auth/presentation/pages/explora_page.dart';
import 'package:komotia/shared/widget/cart_content_widget.dart';
import 'package:komotia/shared/widget/category_section.dart';
import 'package:komotia/shared/widget/custom_app_bar.dart';
import 'package:komotia/shared/widget/custom_bottom_nav_bar.dart';
import 'package:komotia/shared/widget/custom_drawer.dart';
import 'package:komotia/shared/widget/free_shipping_product_section.dart';
import 'package:komotia/shared/widget/promo_banner_section.dart';
import 'package:komotia/shared/widget/recommendation_section.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  void _onItemTapped(int index) {
    if (index < 0 || index > 3) {
      return;
    }

    setState(() {
      _selectedIndex = index;
    });
  }

  void _openExploraPage() {
    // Index 1 adalah tab Jelajahi/Explora.
    _onItemTapped(1);
  }

  Widget _buildHomeContent() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PromoBannerSection(onShopNow: _openExploraPage),

            const SizedBox(height: 32),

            const CategorySection(),

            const SizedBox(height: 32),

            FreeShippingProductsSection(onSeeAll: _openExploraPage),

            const SizedBox(height: 32),

            RecommendationSection(onSeeAll: _openExploraPage),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color backgroundColor = Color(0xFFF2F3EC);

    final List<Widget> pages = [
      _buildHomeContent(),
      const ExploraPage(),
      const CartContentWidget(),
      const BuyerDashboardPage(),
    ];

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: const CustomAppBar(),
      drawer: CustomDrawer(onNavigateToTab: _onItemTapped),
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: CustomBottomNavBar(
        selectedIndex: _selectedIndex,
        onItemTapped: _onItemTapped,
      ),
    );
  }
}
