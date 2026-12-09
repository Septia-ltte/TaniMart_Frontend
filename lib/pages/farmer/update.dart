
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EditProduct extends StatefulWidget {
  final Map product;

  const EditProduct({
    super.key,
    required this.product,
  });

  @override
  State<EditProduct> createState() => _EditProductState();
}

class _EditProductState extends State<EditProduct> {
  static const String baseUrl = 'https://tanimart-be.vercel.app/api/v1';

  final Color primary = const Color(0xFF174D2A);
  final Color background = const Color(0xFFF5F6F4);

  final formKey = GlobalKey<FormState>();
  final ImagePicker picker = ImagePicker();

  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final priceController = TextEditingController();
  final stockController = TextEditingController();
  final unitController = TextEditingController();

  List categories = [];

  int? selectedCategory;
  String selectedType = 'regular';
  String selectedStatus = 'published';

  DateTime? harvestDate;
  DateTime? preOrderDate;

  File? selectedImage;

  String token = '';

  bool isLoading = false;
  bool isFetchingCategories = true;

  @override
  void initState() {
    super.initState();

    initializeProduct();
  }

  void initializeProduct() {
    final product = widget.product;

    titleController.text = product['title']?.toString() ?? '';
    descriptionController.text =
        product['description']?.toString() ?? '';
    priceController.text = product['price']?.toString() ?? '';
    stockController.text = product['stock']?.toString() ?? '0';
    unitController.text = product['unit']?.toString() ?? '';

    selectedCategory = int.tryParse(
      product['categoryId']?.toString() ?? '',
    );

    selectedType = product['type']?.toString() ?? 'regular';
    selectedStatus = product['status']?.toString() ?? 'published';

    harvestDate = parseDate(product['harvestDate']);
    preOrderDate = parseDate(product['preOrder']);

    initializeData();
  }

  DateTime? parseDate(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return null;
    }

    return DateTime.tryParse(value.toString());
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    priceController.dispose();
    stockController.dispose();
    unitController.dispose();
    super.dispose();
  }

  Future<void> initializeData() async {
    final prefs = await SharedPreferences.getInstance();

    token = prefs.getString('token') ?? '';

    await fetchCategories();
  }

  Future<void> fetchCategories() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/categories'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        final List data = result['data']['categories'] ?? [];

        if (!mounted) return;

        setState(() {
          categories = data;
          isFetchingCategories = false;
        });
      } else {
        throw Exception(response.body);
      }
    } catch (e) {
      debugPrint('Fetch categories error: $e');

      if (!mounted) return;

      setState(() {
        isFetchingCategories = false;
      });

      showMessage('Gagal mengambil kategori: $e');
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> pickImage() async {
    try {
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1200,
      );

      if (image != null && mounted) {
        setState(() {
          selectedImage = File(image.path);
        });
      }
    } catch (e) {
      showMessage('Gagal memilih gambar: $e');
    }
  }

  Future<void> pickDate({required bool isHarvest}) async {
    final currentDate = isHarvest ? harvestDate : preOrderDate;

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: currentDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: primary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        if (isHarvest) {
          harvestDate = picked;
        } else {
          preOrderDate = picked;
        }
      });
    }
  }

  String formatDate(DateTime? date) {
    if (date == null) return 'Pilih tanggal';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String apiDate(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Widget buildLabel(String label, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: Color(0xFF174D2A),
            ),
          ),
          if (required)
            const Text(
              ' *',
              style: TextStyle(color: Colors.red),
            ),
        ],
      ),
    );
  }

  InputDecoration inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: Colors.grey.shade400,
        fontSize: 13,
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 13,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Color(0xFFD5E2D0),width: 1.2,),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Color(0xFFD5E2D0),width: 1.2,),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primary, width: 1.5),
      ),
    );
  }

  Widget buildTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
    bool required = false,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildLabel(label, required: required),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          decoration: inputDecoration(hint),
          validator: required
              ? (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '$label wajib diisi';
                  }

                  if (keyboardType == TextInputType.number) {
                    final number = double.tryParse(value);

                    if (number == null || number < 0) {
                      return '$label harus berupa angka yang valid';
                    }
                  }

                  return null;
                }
              : null,
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget buildCategoryDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildLabel('Kategori', required: true),
        DropdownButtonFormField<int>(
          value: categories.any(
            (category) =>
                int.tryParse(category['id'].toString()) ==
                selectedCategory,
          )
              ? selectedCategory
              : null,
          isExpanded: true,
          decoration: inputDecoration('Pilih kategori produk'),
          items: categories.map<DropdownMenuItem<int>>((category) {
            return DropdownMenuItem<int>(
              value: int.tryParse(category['id'].toString()),
              child: Text(
                category['name'].toString(),
                style: const TextStyle(fontSize: 13),
              ),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              selectedCategory = value;
            });
          },
          validator: (value) {
            if (value == null) {
              return 'Kategori wajib dipilih';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget buildDropdown({
    required String label,
    required String value,
    required List<String> values,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildLabel(label, required: true),
        DropdownButtonFormField<String>(
          value: values.contains(value) ? value : values.first,
          decoration: inputDecoration('Pilih $label'),
          items: values.map((item) {
            return DropdownMenuItem(
              value: item,
              child: Text(
                item,
                style: const TextStyle(fontSize: 13),
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget buildDateField({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildLabel(label),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 15,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Color(0xFFD5E2D0),width: 1.2,),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_month_outlined,
                  color: primary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    formatDate(date),
                    style: TextStyle(
                      fontSize: 13,
                      color: date == null
                          ? Colors.grey.shade400
                          : Colors.black87,
                    ),
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down,
                  color: Colors.grey,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget imageField() {
    final imageUrl = widget.product['imageUrl']?.toString() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildLabel('Foto Produk'),
        InkWell(
          onTap: pickImage,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: double.infinity,
            height: 190,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFD5E2D0),
                width: 1.2,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: selectedImage != null
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.file(
                          selectedImage!,
                          fit: BoxFit.cover,
                        ),
                        Positioned(
                          top: 10,
                          right: 10,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFD5E2D0),
                                width: 1.2,
                              ),
                            ),
                            child: Icon(
                              Icons.edit,
                              color: primary,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    )
                  : imageUrl.isNotEmpty
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) {
                                return const Center(
                                  child: Icon(
                                    Icons.image_not_supported_outlined,
                                    size: 45,
                                    color: Colors.grey,
                                  ),
                                );
                              },
                            ),
                            Positioned(
                              top: 10,
                              right: 10,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFD5E2D0),
                                    width: 1.2,
                                  ),
                                ),
                                child: Icon(
                                  Icons.edit,
                                  color: primary,
                                  size: 20,
                                ),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 42,
                              color: primary,
                            ),
                            const SizedBox(height: 10),
                            const Text('Pilih Foto Produk'),
                          ],
                        ),
            ),
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  Future<void> updateProduct() async {
    if (!formKey.currentState!.validate()) return;

    if (selectedCategory == null) {
      showMessage('Silakan pilih kategori produk.');
      return;
    }

    if (token.isEmpty) {
      showMessage('Sesi login tidak ditemukan. Silakan login kembali.');
      return;
    }

    final productId = widget.product['id'];

    if (productId == null) {
      showMessage('ID produk tidak ditemukan.');
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final request = http.MultipartRequest(
        'PATCH',
        Uri.parse('$baseUrl/posts/$productId'),
      );

      request.headers['Authorization'] = 'Bearer $token';

      request.fields.addAll({
        'categoryId': selectedCategory.toString(),
        'title': titleController.text.trim(),
        'description': descriptionController.text.trim(),
        'type': selectedType,
        'price': priceController.text.trim(),
        'stock': stockController.text.trim(),
        'unit': unitController.text.trim(),
        'status': selectedStatus,
      });

      if (harvestDate != null) {
        request.fields['harvestDate'] = apiDate(harvestDate!);
      }

      if (preOrderDate != null) {
        request.fields['preOrder'] = apiDate(preOrderDate!);
      }

      // Hanya mengirim gambar jika farmer memilih gambar baru.
      if (selectedImage != null) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'image',
            selectedImage!.path,
          ),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(
        streamedResponse,
      );
      debugPrint('STATUS CODE: ${response.statusCode}');
      debugPrint('RESPONSE BODY: ${response.body}');

      if (response.statusCode == 200 ||
          response.statusCode == 204) {
        if (!mounted) return;

        showMessage('Produk berhasil diperbarui!');
        Navigator.pop(context, true);
      } else {
        String message = 'Gagal memperbarui produk';

        if (response.body.isNotEmpty) {
          try {
            final result = jsonDecode(response.body);
            message = result['message']?.toString() ?? message;
          } catch (_) {
            message = response.body;
          }
        }

        throw Exception(message);
      }
    } catch (e) {
      debugPrint('Update product error: $e');
      showMessage('Gagal memperbarui produk: $e');
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Edit Produk',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: isFetchingCategories
          ? Center(
              child: CircularProgressIndicator(color: primary),
            )
          : Form(
              key: formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  imageField(),

                  buildTextField(
                    label: 'Nama Produk',
                    controller: titleController,
                    hint: 'Contoh: Bayam Segar',
                    required: true,
                  ),

                  buildCategoryDropdown(),

                  buildTextField(
                    label: 'Deskripsi',
                    controller: descriptionController,
                    hint: 'Ceritakan tentang produkmu...',
                    maxLines: 3,
                  ),

                  buildDropdown(
                    label: 'Jenis Produk',
                    value: selectedType,
                    values: const [
                      'regular',
                      'package',
                      'surprise_bag',
                      'pre_order',
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          selectedType = value;
                        });
                      }
                    },
                  ),

                  buildTextField(
                    label: 'Harga',
                    controller: priceController,
                    hint: 'Contoh: 15000',
                    required: true,
                    keyboardType: TextInputType.number,
                  ),

                  buildTextField(
                    label: 'Stok',
                    controller: stockController,
                    hint: 'Masukkan jumlah stok',
                    required: true,
                    keyboardType: TextInputType.number,
                  ),

                  buildTextField(
                    label: 'Satuan',
                    controller: unitController,
                    hint: 'Contoh: kg, ikat, pcs',
                    required: true,
                  ),

                  buildDateField(
                    label: 'Tanggal Panen',
                    date: harvestDate,
                    onTap: () => pickDate(isHarvest: true),
                  ),

                  buildDateField(
                    label: 'Tanggal Pre-Order',
                    date: preOrderDate,
                    onTap: () => pickDate(isHarvest: false),
                  ),

                  buildDropdown(
                    label: 'Status Produk',
                    value: selectedStatus,
                    values: const [
                      'published',
                      'draft',
                      'inactive',
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          selectedStatus = value;
                        });
                      }
                    },
                  ),

                  const SizedBox(height: 10),

                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : updateProduct,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Simpan Perubahan',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 25),
                ],
              ),
            ),
    );
  }
}
