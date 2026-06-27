import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:komotia/shared/models/barang_model.dart';
import 'package:komotia/shared/provider/barang_provider.dart';
import 'package:komotia/shared/widget/product_card.dart';

class ExploraPage extends StatefulWidget {
  final String? initialQuery;

  const ExploraPage({super.key, this.initialQuery});

  @override
  State<ExploraPage> createState() => _ExploraPageState();
}

class _ExploraPageState extends State<ExploraPage> {
  static const Color primaryGreen = Color(0xFF4B5320);

  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _selectedCategory = 'Semua';

  final List<_CategoryFilter> _categories = const <_CategoryFilter>[
    _CategoryFilter(label: 'Semua', categoryIds: <int>{}, aliases: <String>[]),
    _CategoryFilter(
      label: 'Bibit',
      categoryIds: <int>{3},
      aliases: <String>['bibit', 'bibit tanaman'],
    ),
    _CategoryFilter(
      label: 'Pupuk',
      categoryIds: <int>{1, 2},
      aliases: <String>['pupuk', 'pupuk organik'],
    ),
    _CategoryFilter(
      label: 'Alat Tani',
      categoryIds: <int>{5},
      aliases: <String>['alat tani', 'alat pertanian'],
    ),
    _CategoryFilter(
      label: 'Pestisida',
      categoryIds: <int>{6},
      aliases: <String>['pestisida'],
    ),
    _CategoryFilter(
      label: 'Elektronik',
      categoryIds: <int>{4},
      aliases: <String>['elektronik'],
    ),
  ];

  @override
  void initState() {
    super.initState();

    _applyInitialQuery();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final BarangProvider provider = context.read<BarangProvider>();

      if (provider.listBarang.isEmpty) {
        provider.fetchBarang();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _normalizeText(String? value) {
    return value?.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ') ?? '';
  }

  _CategoryFilter? _findCategoryFilter(String value) {
    final String normalizedValue = _normalizeText(value);

    for (final _CategoryFilter category in _categories) {
      if (_normalizeText(category.label) == normalizedValue) {
        return category;
      }

      final bool aliasMatches = category.aliases.any((String alias) {
        return _normalizeText(alias) == normalizedValue;
      });

      if (aliasMatches) {
        return category;
      }
    }

    return null;
  }

  void _applyInitialQuery() {
    final String initialValue = widget.initialQuery?.trim() ?? '';

    if (initialValue.isEmpty) {
      return;
    }

    final _CategoryFilter? categoryFilter = _findCategoryFilter(initialValue);

    if (categoryFilter != null && categoryFilter.label != 'Semua') {
      _selectedCategory = categoryFilter.label;

      _searchQuery = '';
      _searchController.clear();

      return;
    }

    _searchQuery = initialValue.toLowerCase();

    _searchController.text = initialValue;
  }

  _CategoryFilter _getSelectedCategoryFilter() {
    return _categories.firstWhere(
      (_CategoryFilter category) {
        return category.label == _selectedCategory;
      },
      orElse: () {
        return _categories.first;
      },
    );
  }

  bool _matchesSearch(BarangModel product) {
    if (_searchQuery.isEmpty) {
      return true;
    }

    final String productName = _normalizeText(product.namaProduct);

    final String description = _normalizeText(product.deskripsi);

    final String category = _normalizeText(product.category);

    final String query = _normalizeText(_searchQuery);

    return productName.contains(query) ||
        description.contains(query) ||
        category.contains(query);
  }

  bool _matchesCategory(BarangModel product) {
    final _CategoryFilter selectedFilter = _getSelectedCategoryFilter();

    if (selectedFilter.label == 'Semua') {
      return true;
    }

    /*
     * Gunakan id_category sebagai
     * pemeriksaan utama.
     *
     * Backend saat ini masih dapat
     * mengirim category = null, tetapi
     * id_category tetap tersedia.
     */
    final int? productCategoryId = product.idCategory;

    if (productCategoryId != null &&
        selectedFilter.categoryIds.contains(productCategoryId)) {
      return true;
    }

    /*
     * Nama kategori digunakan sebagai
     * pemeriksaan cadangan apabila
     * backend sudah mengirim category.
     */
    final String productCategory = _normalizeText(product.category);

    if (productCategory.isEmpty) {
      return false;
    }

    return selectedFilter.aliases.any((String alias) {
      final String normalizedAlias = _normalizeText(alias);

      return productCategory == normalizedAlias ||
          productCategory.contains(normalizedAlias);
    });
  }

  List<BarangModel> _filterProducts(List<BarangModel> products) {
    return products.where((BarangModel product) {
      return _matchesSearch(product) && _matchesCategory(product);
    }).toList();
  }

  void _selectCategory(String category) {
    if (_selectedCategory == category) {
      return;
    }

    setState(() {
      _selectedCategory = category;
    });
  }

  void _clearSearch() {
    _searchController.clear();

    setState(() {
      _searchQuery = '';
    });
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onChanged: (String value) {
            setState(() {
              _searchQuery = value.toLowerCase();
            });
          },
          decoration: InputDecoration(
            hintText: 'Cari produk...',
            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
            prefixIcon: const Icon(Icons.search, color: primaryGreen),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: _clearSearch,
                    icon: const Icon(Icons.clear, color: Colors.grey),
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryFilters() {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        separatorBuilder: (BuildContext context, int index) {
          return const SizedBox(width: 8);
        },
        itemBuilder: (BuildContext context, int index) {
          final _CategoryFilter category = _categories[index];

          final bool isSelected = _selectedCategory == category.label;

          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                _selectCategory(category.label);
              },
              borderRadius: BorderRadius.circular(24),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? primaryGreen : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isSelected ? primaryGreen : Colors.grey.shade300,
                    width: 1.2,
                  ),
                  boxShadow: isSelected
                      ? <BoxShadow>[
                          BoxShadow(
                            color: primaryGreen.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : <BoxShadow>[],
                ),
                child: Text(
                  category.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? Colors.white : const Color(0xFF4A4A4A),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(child: CircularProgressIndicator(color: primaryGreen));
  }

  Widget _buildEmptyState(BarangProvider provider) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return RefreshIndicator(
          color: primaryGreen,
          onRefresh: provider.fetchBarang,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: <Widget>[
              SizedBox(
                height: constraints.maxHeight,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.search_off_rounded,
                          size: 64,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'Produk "$_searchQuery" '
                                    'tidak ditemukan'
                              : 'Belum ada produk '
                                    'pada kategori '
                                    '$_selectedCategory',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _selectedCategory = 'Semua';

                              _searchQuery = '';

                              _searchController.clear();
                            });
                          },
                          icon: const Icon(Icons.restart_alt),
                          label: const Text('Tampilkan Semua'),
                          style: TextButton.styleFrom(
                            foregroundColor: primaryGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProductGrid(
    List<BarangModel> products,
    BarangProvider provider,
  ) {
    return RefreshIndicator(
      color: primaryGreen,
      onRefresh: provider.fetchBarang,
      child: GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.58,
        ),
        itemCount: products.length,
        itemBuilder: (BuildContext context, int index) {
          return ProductCard(barang: products[index]);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        _buildSearchField(),
        const SizedBox(height: 12),
        _buildCategoryFilters(),
        const SizedBox(height: 16),
        Expanded(
          child: Consumer<BarangProvider>(
            builder:
                (BuildContext context, BarangProvider provider, Widget? child) {
                  if (provider.isLoading) {
                    return _buildLoadingState();
                  }

                  final List<BarangModel> filteredProducts = _filterProducts(
                    provider.listBarang,
                  );

                  if (filteredProducts.isEmpty) {
                    return _buildEmptyState(provider);
                  }

                  return _buildProductGrid(filteredProducts, provider);
                },
          ),
        ),
      ],
    );
  }
}

class _CategoryFilter {
  final String label;
  final Set<int> categoryIds;
  final List<String> aliases;

  const _CategoryFilter({
    required this.label,
    required this.categoryIds,
    required this.aliases,
  });
}
