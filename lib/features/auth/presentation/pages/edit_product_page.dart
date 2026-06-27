import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:komotia/shared/provider/auth_provider.dart';
import 'package:komotia/shared/service/api_service.dart';
import 'package:komotia/shared/service/product_upload_service.dart';

class EditProductPage extends StatefulWidget {
  final Map<String, dynamic> product;

  const EditProductPage({super.key, required this.product});

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  static const Color primaryGreen = Color(0xFF4B5320);

  static const Color lightGreen = Color(0xFFE5F0D3);

  static const Color backgroundColor = Color(0xFFF9F9F6);

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final ProductUploadService _productUploadService = ProductUploadService();

  final ImagePicker _imagePicker = ImagePicker();

  final TextEditingController _nameController = TextEditingController();

  final TextEditingController _descriptionController = TextEditingController();

  final TextEditingController _priceController = TextEditingController();

  final TextEditingController _stockController = TextEditingController();

  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;

  bool _isSaving = false;
  bool _isReadingImage = false;

  int _selectedCategoryId = 1;
  String _selectedUnit = 'Kg';

  final List<Map<String, dynamic>> _categoryOptions = <Map<String, dynamic>>[
    <String, dynamic>{'id': 1, 'name': 'Pupuk'},
    <String, dynamic>{'id': 2, 'name': 'Pupuk Organik'},
    <String, dynamic>{'id': 3, 'name': 'Bibit'},
    <String, dynamic>{'id': 4, 'name': 'Elektronik'},
    <String, dynamic>{'id': 5, 'name': 'Alat Pertanian'},
  ];

  final List<String> _unitOptions = <String>[
    'Kg',
    'Liter',
    'Karung',
    'Pcs',
    'Gram',
  ];

  int? get _productId {
    final dynamic rawId = widget.product['id_product'];

    if (rawId is int) {
      return rawId;
    }

    return int.tryParse(rawId?.toString() ?? '');
  }

  String? get _currentImageUrl {
    final String? storedImage =
        widget.product['gambar']?.toString() ??
        widget.product['gambar_url']?.toString();

    return ApiService.getFileUrl(storedImage);
  }

  String get _selectedCategoryName {
    final Map<String, dynamic> category = _categoryOptions.firstWhere(
      (Map<String, dynamic> item) {
        return item['id'] == _selectedCategoryId;
      },
      orElse: () {
        return _categoryOptions.first;
      },
    );

    return category['name'].toString();
  }

  @override
  void initState() {
    super.initState();

    _nameController.text = widget.product['nama_product']?.toString() ?? '';

    _descriptionController.text = widget.product['deskripsi']?.toString() ?? '';

    _priceController.text = _initialIntegerText(
      widget.product['harga'] ?? widget.product['price'],
    );

    _stockController.text = _initialIntegerText(widget.product['stok']);

    final int? categoryId = int.tryParse(
      widget.product['id_category']?.toString() ?? '',
    );

    if (categoryId != null && categoryId > 0) {
      final bool categoryExists = _categoryOptions.any((
        Map<String, dynamic> item,
      ) {
        return item['id'] == categoryId;
      });

      if (!categoryExists) {
        _categoryOptions.add(<String, dynamic>{
          'id': categoryId,
          'name': 'Kategori $categoryId',
        });
      }

      _selectedCategoryId = categoryId;
    }

    final String existingUnit =
        widget.product['satuan']?.toString().trim() ?? '';

    if (existingUnit.isNotEmpty) {
      if (!_unitOptions.contains(existingUnit)) {
        _unitOptions.add(existingUnit);
      }

      _selectedUnit = existingUnit;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  String _initialIntegerText(dynamic value) {
    if (value is num) {
      return value.round().toString();
    }

    final double? parsed = double.tryParse(value?.toString() ?? '');

    return parsed?.round().toString() ?? '';
  }

  int? _parseInteger(String value) {
    final String normalized = value
        .replaceAll('.', '')
        .replaceAll(',', '')
        .replaceAll(' ', '')
        .trim();

    return int.tryParse(normalized);
  }

  String? _requiredValidator(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName wajib diisi';
    }

    return null;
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
        duration: Duration(seconds: isError ? 6 : 3),
      ),
    );
  }

  Future<void> _showImageOptions() async {
    if (_isSaving || _isReadingImage) {
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Ganti Foto Produk',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 18),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: lightGreen,
                    child: Icon(Icons.camera_alt_outlined, color: primaryGreen),
                  ),
                  title: const Text(
                    'Ambil dari Kamera',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);

                    _pickImage(ImageSource.camera);
                  },
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: lightGreen,
                    child: Icon(
                      Icons.photo_library_outlined,
                      color: primaryGreen,
                    ),
                  ),
                  title: const Text(
                    'Pilih dari Galeri',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);

                    _pickImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );

      if (image == null || !mounted) {
        return;
      }

      setState(() {
        _isReadingImage = true;
      });

      final Uint8List bytes = await image.readAsBytes();

      if (!mounted) {
        return;
      }

      const int maximumSize = 5 * 1024 * 1024;

      if (bytes.length > maximumSize) {
        setState(() {
          _isReadingImage = false;
        });

        _showMessage('Ukuran foto melebihi 5 MB.', isError: true);

        return;
      }

      setState(() {
        _selectedImage = image;
        _selectedImageBytes = bytes;
        _isReadingImage = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isReadingImage = false;
      });

      _showMessage(
        'Gagal memilih foto produk: '
        '$error',
        isError: true,
      );
    }
  }

  void _cancelNewImage() {
    setState(() {
      _selectedImage = null;
      _selectedImageBytes = null;
    });
  }

  Future<void> _submitProduct() async {
    if (_isSaving) {
      return;
    }

    final bool formValid = _formKey.currentState?.validate() ?? false;

    if (!formValid) {
      return;
    }

    final int? productId = _productId;

    if (productId == null || productId <= 0) {
      _showMessage('ID produk tidak valid.', isError: true);

      return;
    }

    final int? price = _parseInteger(_priceController.text);

    final int? stock = _parseInteger(_stockController.text);

    if (price == null || price <= 0) {
      _showMessage('Harga produk tidak valid.', isError: true);

      return;
    }

    if (stock == null || stock < 0) {
      _showMessage('Stok produk tidak valid.', isError: true);

      return;
    }

    final int? userId = context.read<AuthProvider>().userId;

    if (userId == null) {
      _showMessage(
        'ID pengguna tidak ditemukan. '
        'Silakan login kembali.',
        isError: true,
      );

      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    try {
      final Map<String, dynamic> result = await _productUploadService
          .updateProductWithImage(
            productId: productId,
            productName: _nameController.text,
            description: _descriptionController.text,
            price: price,
            stock: stock,
            unit: _selectedUnit,
            userId: userId,
            categoryId: _selectedCategoryId,
            categoryName: _selectedCategoryName,
            image: _selectedImage,
          );

      if (!mounted) {
        return;
      }

      if (result['success'] != true) {
        _showMessage(
          result['message']?.toString() ?? 'Produk gagal diperbarui.',
          isError: true,
        );

        return;
      }

      _showMessage(
        result['message']?.toString() ?? 'Produk berhasil diperbarui.',
      );

      await Future<void>.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (error) {
      _showMessage('Terjadi kesalahan: $error', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _buildImageFallback() {
    return Container(
      color: lightGreen,
      alignment: Alignment.center,
      child: const Icon(
        Icons.inventory_2_outlined,
        color: primaryGreen,
        size: 54,
      ),
    );
  }

  Widget _buildImagePicker() {
    if (_isReadingImage) {
      return Container(
        width: double.infinity,
        height: 220,
        decoration: BoxDecoration(
          color: const Color(0xFFF4F5F0),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: primaryGreen),
        ),
      );
    }

    if (_selectedImageBytes != null) {
      return Container(
        width: double.infinity,
        height: 220,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Image.memory(_selectedImageBytes!, fit: BoxFit.cover),
            Positioned(
              top: 10,
              right: 10,
              child: Material(
                color: Colors.black54,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Batalkan foto baru',
                  onPressed: _isSaving ? null : _cancelNewImage,
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ),
            ),
            Positioned(
              left: 10,
              bottom: 10,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _showImageOptions,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Ganti Lagi'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: primaryGreen,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final String? imageUrl = _currentImageUrl;

    return Container(
      width: double.infinity,
      height: 220,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFF4F5F0),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (imageUrl != null)
            Image.network(
              imageUrl,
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

                    return const Center(
                      child: CircularProgressIndicator(
                        color: primaryGreen,
                        strokeWidth: 2,
                      ),
                    );
                  },
              errorBuilder:
                  (BuildContext context, Object error, StackTrace? stackTrace) {
                    return _buildImageFallback();
                  },
            )
          else
            _buildImageFallback(),
          Positioned(
            left: 10,
            bottom: 10,
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _showImageOptions,
              icon: const Icon(Icons.photo_camera_outlined, size: 18),
              label: Text(imageUrl == null ? 'Pilih Foto' : 'Ganti Foto'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: primaryGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({required String label, IconData? icon}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: icon == null ? null : Icon(icon),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade500),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryGreen, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        title: const Text(
          'Edit Produk',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Foto Produk',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 5),
              Text(
                'Foto lama tetap digunakan '
                'apabila tidak diganti.',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
              const SizedBox(height: 14),
              _buildImagePicker(),
              const SizedBox(height: 24),
              const Text(
                'Informasi Produk',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: _inputDecoration(
                  label: 'Nama Produk',
                  icon: Icons.inventory_2_outlined,
                ),
                validator: (String? value) {
                  return _requiredValidator(value, 'Nama produk');
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                minLines: 3,
                maxLines: 5,
                textAlignVertical: TextAlignVertical.top,
                decoration: _inputDecoration(
                  label: 'Deskripsi Produk',
                ).copyWith(alignLabelWithHint: true),
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        label: 'Harga (Rp)',
                        icon: Icons.attach_money,
                      ),
                      validator: (String? value) {
                        final String? emptyError = _requiredValidator(
                          value,
                          'Harga',
                        );

                        if (emptyError != null) {
                          return emptyError;
                        }

                        final int? parsed = _parseInteger(value!);

                        if (parsed == null || parsed <= 0) {
                          return 'Harga tidak valid';
                        }

                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _stockController,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      decoration: _inputDecoration(label: 'Stok'),
                      validator: (String? value) {
                        final String? emptyError = _requiredValidator(
                          value,
                          'Stok',
                        );

                        if (emptyError != null) {
                          return emptyError;
                        }

                        final int? parsed = _parseInteger(value!);

                        if (parsed == null || parsed < 0) {
                          return 'Stok tidak valid';
                        }

                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<int>(
                      initialValue: _selectedCategoryId,
                      isExpanded: true,
                      decoration: _inputDecoration(
                        label: 'Kategori',
                        icon: Icons.category_outlined,
                      ),
                      items: _categoryOptions.map((
                        Map<String, dynamic> category,
                      ) {
                        return DropdownMenuItem<int>(
                          value: category['id'] as int,
                          child: Text(
                            category['name'].toString(),
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: _isSaving
                          ? null
                          : (int? value) {
                              if (value == null) {
                                return;
                              }

                              setState(() {
                                _selectedCategoryId = value;
                              });
                            },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedUnit,
                      isExpanded: true,
                      decoration: _inputDecoration(label: 'Satuan'),
                      items: _unitOptions.map((String unit) {
                        return DropdownMenuItem<String>(
                          value: unit,
                          child: Text(unit, overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: _isSaving
                          ? null
                          : (String? value) {
                              if (value == null) {
                                return;
                              }

                              setState(() {
                                _selectedUnit = value;
                              });
                            },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _submitProduct,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.save_outlined, color: Colors.white),
                  label: Text(
                    _isSaving ? 'Menyimpan Perubahan...' : 'Simpan Perubahan',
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
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}
