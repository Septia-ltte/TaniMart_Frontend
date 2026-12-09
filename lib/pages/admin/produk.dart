
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tanimart_sas/pages/admin/beranda.dart';
import 'package:tanimart_sas/pages/admin/pengaturan.dart';
import 'package:tanimart_sas/pages/admin/pengguna.dart';

class Produk_Admin extends StatefulWidget {
  const Produk_Admin({super.key});

  @override
  State<Produk_Admin> createState() => _Produk_AdminState();
}

class _Produk_AdminState extends State<Produk_Admin> {
  static const String baseUrl = 'https://tanimart-be.vercel.app/api/v1';

  int selectedIndex = 2;
  bool isLoading = true;

  String selectedCategory = 'Semua';

  final TextEditingController searchController = TextEditingController();

  List<Map<String, dynamic>> products = [];
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> users = [];

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // MENGAMBIL DATA DARI API
  Future<Map<String, dynamic>> fetchData(String endpoint) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null || token.isEmpty) {
      throw Exception('Token tidak ditemukan. Silakan login kembali.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl$endpoint'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Gagal mengambil data $endpoint');
    }

    return jsonDecode(utf8.decode(response.bodyBytes))
        as Map<String, dynamic>;
  }

  // MENGOLAH RESPONSE API
  List<Map<String, dynamic>> extractList(
    Map<String, dynamic> response,
    String key,
  ) {
    final data = response['data'];

    dynamic result;

    if (data is List) {
      result = data;
    } else if (data is Map) {
      result = data[key];
    } else {
      result = response[key];
    }

    if (result is! List) return [];

    return result
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  // MENGAMBIL PRODUK, KATEGORI, DAN PENGGUNA
  Future<void> fetchProducts() async {
    if (mounted) {
      setState(() => isLoading = true);
    }

    try {
      final results = await Future.wait([
        fetchData('/posts'),
        fetchData('/categories'),
        fetchData('/users'),
      ]);

      final productData = extractList(results[0], 'products');
      final categoryData = extractList(results[1], 'categories');
      final userData = extractList(results[2], 'users');

      if (!mounted) return;

      setState(() {
        products = productData;
        categories = categoryData;
        users = userData;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat produk: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // MENGAMBIL NAMA KATEGORI
  String getCategoryName(dynamic categoryId) {
    final category = categories.where(
      (item) => item['id'].toString() == categoryId.toString(),
    );

    if (category.isEmpty) return 'Kategori lainnya';

    return category.first['name'] ?? 'Kategori lainnya';
  }

  // MENGAMBIL NAMA PETANI
  String getFarmerName(dynamic farmerId) {
    final farmer = users.where(
      (item) =>
          item['id'].toString() == farmerId.toString(),
    );

    if (farmer.isEmpty) return 'Petani #$farmerId';

    return farmer.first['username'] ??
        farmer.first['name'] ??
        'Petani';
  }


  // MENERJEMAHKAN TYPE PRODUK
  String getTypeName(dynamic type) {
    switch (type?.toString()) {
      case 'regular':
        return 'Regular';
      case 'pre_order':
        return 'Pre-Order';
      case 'surprise_bag':
        return 'Harvest Bag';
      case 'package':
        return 'Package';
      default:
        return 'Lainnya';
    }
  }

  // WARNA LABEL TYPE
  Color getTypeColor(String type) {
    switch (type) {
      case 'Regular':
        return const Color(0xFFE5F1DF);
      case 'Pre-Order':
        return const Color(0xFFFFEFCB);
      case 'Harvest Bag':
        return const Color(0xFFE6E4FA);
      case 'Package':
        return const Color(0xFFDDEDF8);
      default:
        return const Color(0xFFEEEEEE);
    }
  }

  Color getTypeTextColor(String type) {
    switch (type) {
      case 'Regular':
        return const Color(0xFF4B762C);
      case 'Pre-Order':
        return const Color(0xFFAD7816);
      case 'Harvest Bag':
        return const Color(0xFF6654A3);
      case 'Package':
        return const Color(0xFF28749B);
      default:
        return Colors.grey;
    }
  }


  // FILTER PRODUK
  List<Map<String, dynamic>> get filteredProducts {
    return products.where((product) {
      final categoryName = getCategoryName(product['categoryId']);

      final matchesCategory = selectedCategory == 'Semua' ||
          categoryName == selectedCategory;

      final title = (product['title'] ?? '').toString().toLowerCase();
      final farmer = getFarmerName(product['farmerId']).toLowerCase();
      final keyword = searchController.text.toLowerCase();

      final matchesSearch =
          title.contains(keyword) || farmer.contains(keyword);

      return matchesCategory && matchesSearch;
    }).toList();
  }

  // FORMAT HARGA
  String formatPrice(dynamic value) {
    final price = double.tryParse(value?.toString() ?? '') ?? 0;

    return price.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFFF3F6EE);

    return Scaffold(
      backgroundColor: background,
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: fetchProducts,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildHeader(),
                buildSearch(),
                buildCategories(),
                buildProductTitle(),
                buildProductList(),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: buildBottomNavigation(),
    );
  }

  Widget buildHeader() {
    return Container(
      height: 180,
      width: double.infinity,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        image: DecorationImage(
          image: AssetImage('assets/produk box.png'),
          fit: BoxFit.cover,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 30, 20, 20),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(28),
            bottomRight: Radius.circular(28),
          ),
          gradient: LinearGradient(
            colors: [
            const Color(0xFF174D2A).withOpacity(0.75),
            const Color(0xFF174D2A).withOpacity(0.50),
            Colors.transparent,
            ],
            stops: [0.0, 0.45, 1.0],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Produk',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Pantau produk penjual',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    onPressed: () {},
                    icon: const Icon(
                      Icons.notifications_none_rounded,
                      color: Color(0xFF174D2A),
                      size: 25,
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

  // SEARCH
  Widget buildSearch() {
    return Transform.translate(
      offset: const Offset(0, -18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.07),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextField(
            controller: searchController,
            onChanged: (value) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Cari produk',
              hintStyle: TextStyle(fontSize: 13),
              prefixIcon: Icon(
                Icons.search,
                color: Color(0xFF55715B),
                size: 20,
              ),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ),
    );
  }

  // FILTER KATEGORI
  Widget buildCategories() {
    final categoryNames = [
      'Semua',
      ...categories.map((category) => category['name'].toString()),
    ];

    return Transform.translate(
      offset: const Offset(0, -5),
      child: SizedBox(
        height: 42,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: categoryNames.length,
          itemBuilder: (context, index) {
            final category = categoryNames[index];
            final isSelected = selectedCategory == category;

            return GestureDetector(
              onTap: () {
                setState(() {
                  selectedCategory = category;
                });
              },
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 17),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF174D2A)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF174D2A)
                        : const Color(0xFFD8DED5),
                  ),
                ),
                child: Text(
                  category,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? Colors.white
                        : const Color(0xFF34563D),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // JUDUL DAFTAR PRODUK
  Widget buildProductTitle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Daftar Produk',
            style: TextStyle(
              color: Color(0xFF174D2A),
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            '${filteredProducts.length} produk',
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // DAFTAR PRODUK
  Widget buildProductList() {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: CircularProgressIndicator(
            color: Color(0xFF174D2A),
          ),
        ),
      );
    }

    if (filteredProducts.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 45,
                color: Colors.grey,
              ),
              SizedBox(height: 10),
              Text(
                'Belum ada produk',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: filteredProducts.map((product) {
          return buildProductCard(product);
        }).toList(),
      ),
    );
  }

  // KARTU PRODUK
  Widget buildProductCard(Map<String, dynamic> product) {
    final imageUrl = product['imageUrl'] ?? product['image_url'];
    final typeName = getTypeName(product['type']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: const Color(0xFFE5EAE1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // GAMBAR PRODUK
          ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: imageUrl != null && imageUrl.toString().isNotEmpty
                ? Image.network(
                    imageUrl.toString(),
                    width: 65,
                    height: 65,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return buildProductPlaceholder();
                    },
                  )
                : buildProductPlaceholder(),
          ),

          const SizedBox(width: 12),

          // INFORMASI PRODUK
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product['title'] ?? 'Produk tanpa nama',
                  style: const TextStyle(
                    color: Color(0xFF244A2D),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),

                const SizedBox(height: 5),

                Text(
                  'Kategori: ${getCategoryName(product['categoryId'])}',
                  style: const TextStyle(
                    color: Color(0xFF66776A),
                    fontSize: 10,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  'Rp${formatPrice(product['price'])} • '
                  'Stok ${product['stock'] ?? 0} '
                  '${product['unit'] ?? ''}',
                  style: const TextStyle(
                    color: Color(0xFF174D2A),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // LABEL TYPE DI KANAN TENGAH
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: getTypeColor(typeName),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              typeName,
              style: TextStyle(
                color: getTypeTextColor(typeName),
                fontSize: 9,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // GAMBAR PENGGANTI
  Widget buildProductPlaceholder() {
    return Container(
      width: 65,
      height: 65,
      color: const Color(0xFFE8F0DF),
      child: const Icon(
        Icons.eco_outlined,
        color: Color(0xFF67934D),
        size: 28,
      ),
    );
  }

  Widget buildBottomNavigation() {
    return Container(
      margin: const EdgeInsets.fromLTRB(40, 0, 45, 45),
      padding: const EdgeInsets.symmetric(
        vertical: 12,
        horizontal: 8,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF174D2A),
        borderRadius: BorderRadius.circular(35),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          navItem(Icons.home_outlined, 0),
          navItem(Icons.people_outline, 1),
          navItem(Icons.inventory_2_outlined, 2),
          navItem(Icons.shield_outlined, 3),
        ],
      ),
    );
  }

  // NAVIGATION ITEM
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
              MaterialPageRoute(
                builder: (context) => const HomePage_Admin(),
              ),
            );
            break;

          case 1:
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const Pengguna_Admin(),
              ),
            );
            break;

          case 2:
            break;

          case 3:
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const Pengaturan(),
              ),
            );
            break;
        }
      },
      borderRadius: BorderRadius.circular(30),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: selectedIndex == index
              ? Colors.white
              : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: selectedIndex == index
              ? const Color(0xFF174D2A)
              : const Color(0xFFA8D68B),
          size: 21,
        ),
      ),
    );
  }
}
