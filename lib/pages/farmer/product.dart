import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tanimart_sas/pages/farmer/beranda.dart';
import 'package:tanimart_sas/pages/farmer/create.dart';
import 'package:tanimart_sas/pages/farmer/pesanan.dart';
import 'package:tanimart_sas/pages/farmer/profile.dart';
import 'package:tanimart_sas/pages/farmer/update.dart';

class Product_Farmer extends StatefulWidget {
  const Product_Farmer({super.key});

  @override
  State<Product_Farmer> createState() => _Product_FarmerState();
}

class _Product_FarmerState extends State<Product_Farmer> {
  int selectedIndex = 1;

  static const String baseUrl = 'https://tanimart-be.vercel.app/api/v1';

  final Color primary = const Color(0xFF174D2A);
  final Color background = const Color(0xFFF5F6F4);
  static const Color primaryGreen = Color(0xFF174D2A);

  List products = [];
  List categories = [];

  bool isLoading = true;
  int? farmerId;
  String token = '';
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    initializeData();
  }

  Future<void> initializeData() async {
    final prefs = await SharedPreferences.getInstance();

    farmerId = prefs.getInt('userId');
    token = prefs.getString('token') ?? '';

    await fetchCategories();
    await fetchProducts();
  }

  Map<String, String> get headers => {
    'Authorization': 'Bearer $token',
    'Content-Type': 'application/json',
  };

  Future<void> fetchCategories() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/categories'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);

        if (result['data'] != null && result['data']['categories'] != null) {
          categories = result['data']['categories'];
        }
      }
    } catch (e) {
      debugPrint('Error fetch categories: $e');
    }
  }

  Future<void> fetchProducts() async {
    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/posts/farmer'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);

        final List data = result['data']['products'] ?? [];

        if (mounted) {
          setState(() {
            products = data.where((product) {
              return product['farmerId'].toString() == farmerId.toString();
            }).toList();

            isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }

        debugPrint('Fetch products error: ${response.body}');
      }
    } catch (e) {
      debugPrint('Error fetch products: $e');

      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> deleteProduct(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Produk'),
        content: const Text('Apakah kamu yakin ingin menghapus produk ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/posts/$id'),
        headers: headers,
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Produk berhasil dihapus'),
            backgroundColor: Colors.green,
          ),
        );

        fetchProducts();
      } else {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal menghapus produk'),
            backgroundColor: Colors.red,
          ),
        );

        debugPrint('Delete error: ${response.body}');
      }
    } catch (e) {
      debugPrint('Error delete product: $e');
    }
  }

  void navigateToCreate() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CreateProduct()),
    ).then((_) {
      fetchProducts();
    });
  }

  void navigateToEdit(Map product) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => EditProduct(product: product)),
    ).then((_) {
      fetchProducts();
    });
  }

  String formatPrice(dynamic price) {
    final number = double.tryParse(price.toString()) ?? 0;
    return 'Rp ${number.toStringAsFixed(0)}';
  }

  Color statusColor(String status) {
    switch (status) {
      case 'published':
        return Colors.green;
      case 'draft':
        return Colors.orange;
      case 'inactive':
        return Colors.grey;
      default:
        return primary;
    }
  }

  String statusLabel(String status) {
    switch (status) {
      case 'published':
        return 'Dipublikasikan';
      case 'draft':
        return 'Draft';
      case 'inactive':
        return 'Tidak Aktif';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        foregroundColor: primary,
        elevation: 0,
        title: const Text(
          'Produk Saya',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: fetchProducts,
        color: primary,
        child: isLoading
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                children: [
                  // SEARCH PRODUK
                  Container(
                    margin: const EdgeInsets.only(bottom: 22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFD5E2D0),
                        width: 1.2,
                      ),
                    ),
                    child: TextField(
                      controller: searchController,
                      onChanged: (value) {
                        setState(() {
                          searchQuery = value;
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Cari produk...',
                        hintStyle: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 13,
                        ),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Color(0xFF174D2A),
                        ),
                        suffixIcon: searchQuery.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  searchController.clear();
                                  setState(() {
                                    searchQuery = '';
                                  });
                                },
                                icon: const Icon(Icons.close),
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),

                  // JUDUL DAFTAR PRODUK
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Daftar Produk',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF174D2A),
                        ),
                      ),
                      Text(
                        '${products.where((product) {
                          final title = product['title']
                                  ?.toString()
                                  .toLowerCase() ?? '';
                          return title.contains(
                            searchQuery.toLowerCase(),
                          );
                        }).length} produk',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // CARD PRODUK HASIL PENCARIAN
                  ...products.where((product) {
                    final title = product['title']
                            ?.toString()
                            .toLowerCase() ?? '';
                    return title.contains(searchQuery.toLowerCase());
                  }).map(
                    (product) => buildProductCard(product),
                  ),

                  // JIKA PRODUK TIDAK DITEMUKAN
                  if (products.where((product) {
                    final title = product['title']
                            ?.toString()
                            .toLowerCase() ?? '';
                    return title.contains(searchQuery.toLowerCase());
                  }).isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 35),
                      child: Column(
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: 50,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Produk tidak ditemukan',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
      ),


      floatingActionButton: FloatingActionButton(
        onPressed: navigateToCreate,
        backgroundColor: primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),

      bottomNavigationBar: buildBottomNavigation(),
    );
  }

  Widget buildProductCard(Map product) {
    final String imageUrl = product['imageUrl']?.toString() ?? '';
    final String title = product['title']?.toString() ?? 'Tanpa Nama';
    final String status = product['status']?.toString() ?? 'draft';
    final String unit = product['unit']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Color(0xFFD5E2D0), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      width: 90,
                      height: 90,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 90,
                        height: 90,
                        color: Colors.green.shade50,
                        child: const Icon(
                          Icons.image_not_supported_outlined,
                          color: Colors.grey,
                          size: 35,
                        ),
                      ),
                    )
                  : Container(
                      width: 90,
                      height: 90,
                      color: Colors.green.shade50,
                      child: const Icon(
                        Icons.image_outlined,
                        color: Colors.grey,
                        size: 35,
                      ),
                    ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF174D2A),
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    formatPrice(product['price']),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    'Stok: ${product['stock'] ?? 0} ${unit.isNotEmpty ? unit : ''}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),

                  const SizedBox(height: 8),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor(status).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusLabel(status),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: statusColor(status),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Column(
              children: [
                IconButton(
                  onPressed: () => navigateToEdit(product),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: Color(0xFF174D2A),
                  ),
                  tooltip: 'Edit produk',
                ),
                IconButton(
                  onPressed: () {
                    final id = int.tryParse(product['id'].toString());
                    if (id != null) deleteProduct(id);
                  },
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  tooltip: 'Hapus produk',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget buildBottomNavigation() {
    return Container(
      padding: const EdgeInsets.fromLTRB(45, 0, 45, 45),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: primaryGreen,
          borderRadius: BorderRadius.circular(35),
          boxShadow: [
            BoxShadow(
              color: primaryGreen.withOpacity(0.15),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            navItem(Icons.home_outlined, 0),
            navItem(Icons.inventory_2_outlined, 1),
            navItem(Icons.list_alt_rounded, 2),
            navItem(Icons.person_outline_rounded, 3),
          ],
        ),
      ),
    );
  }

  Widget navItem(IconData icon, int index) {
    return InkWell(
      onTap: () {
        if (selectedIndex == index) return;

        setState(() {
          selectedIndex = index;
        });

        switch (index) {
          case 0:
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const HomePage_Farmer()),
            );
            break;

          case 1:
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const Product_Farmer()),
            );
            break;

          case 2:
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const Pesanan_Farmer()),
            );
            break;

          case 3:
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const Profile_Farmer()),
            );
            break;
        }
      },
      borderRadius: BorderRadius.circular(30),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: selectedIndex == index ? Colors.white : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: selectedIndex == index
              ? primaryGreen
              : const Color(0xFFA8D68B),
          size: 21,
        ),
      ),
    );
  }
}
