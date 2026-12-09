
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tanimart_sas/pages/farmer/pesanan.dart';
import 'package:tanimart_sas/pages/farmer/product.dart';
import 'package:tanimart_sas/pages/farmer/profile.dart';

class HomePage_Farmer extends StatefulWidget {
  const HomePage_Farmer({super.key});

  @override
  State<HomePage_Farmer> createState() => _HomePage_FarmerState();
}

class _HomePage_FarmerState extends State<HomePage_Farmer> {
  int selectedIndex = 0;

  static const Color primaryGreen = Color(0xFF174D2A);
  static const Color lightGreen = Color(0xFF59834A);
  static const Color backgroundColor = Colors.white;
  static const Color borderGreen = Color(0xFFDCE7DA);

  final String baseUrl = 'https://tanimart-be.vercel.app/api/v1';

  String username = 'Petani';

  List<dynamic> farmerOrders = [];
  List<dynamic> farmerProducts = [];

  double totalPenjualan = 0;

  bool isLoadingOrders = true;
  bool isLoadingProducts = true;
  bool isLoadingSales = true;

  String? orderError;
  String? productError;

  @override
  void initState() {
    super.initState();
    loadUsername();
    fetchFarmerOrders();
    fetchFarmerProducts();
    fetchFarmerSales();
  }

  // =========================
  // LOAD USERNAME
  // =========================

  Future<void> loadUsername() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      username = prefs.getString('username') ?? 'Petani';
    });
  }

  // =========================
  // GET PESANAN PETANI
  // =========================

  Future<void> fetchFarmerOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.isEmpty) {
        throw Exception('Token login tidak ditemukan');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/orders/farmer'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Gagal mengambil pesanan');
      }

      final result = jsonDecode(response.body);
      final List<dynamic> allOrders = result['data'] ?? [];

      final activeOrders = allOrders.where((order) {
        final status = order['status']?.toString();
        return status != 'completed' && status != 'cancelled';
      }).toList();

      if (!mounted) return;

      setState(() {
        farmerOrders = activeOrders;
        isLoadingOrders = false;
        orderError = null;
      });
    } catch (e) {
      debugPrint('Error pesanan petani: $e');

      if (!mounted) return;

      setState(() {
        isLoadingOrders = false;
        orderError = e.toString();
      });
    }
  }

  Future<void> fetchFarmerSales() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.isEmpty) {
        throw Exception('Token login tidak ditemukan');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/orders/farmer/sales'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      final responseBody = utf8.decode(response.bodyBytes);

      debugPrint('STATUS PENJUALAN: ${response.statusCode}');
      debugPrint('RESPONSE PENJUALAN: $responseBody');

      if (response.statusCode != 200) {
        throw Exception(
          'Gagal mengambil total penjualan: ${response.statusCode}',
        );
      }

      final result = jsonDecode(responseBody);

      final total = double.tryParse(
            result['data']['total'].toString(),
          ) ??
          0;

      if (!mounted) return;

      setState(() {
        totalPenjualan = total;
        isLoadingSales = false;
      });
    } catch (e) {
      debugPrint('ERROR PENJUALAN PETANI: $e');

      if (!mounted) return;

      setState(() {
        isLoadingSales = false;
      });
    }
  }

  Future<void> fetchFarmerProducts() async {
    if (mounted) {
      setState(() {
        isLoadingProducts = true;
        productError = null;
      });
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.isEmpty) {
        throw Exception(
          'Token login tidak ditemukan. Silakan login kembali.',
        );
      }

      final response = await http.get(
        Uri.parse('$baseUrl/posts/farmer'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      final responseBody = utf8.decode(response.bodyBytes);

      debugPrint('STATUS PRODUK: ${response.statusCode}');
      debugPrint('RESPONSE PRODUK: $responseBody');

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          'HTTP ${response.statusCode}: $responseBody',
        );
      }

      final result = jsonDecode(responseBody);

      if (result is! Map<String, dynamic>) {
        throw Exception('Format respons produk tidak valid.');
      }

      final data = result['data'];

      dynamic productData;

      if (data is List) {
        productData = data;
      } else if (data is Map) {
        productData = data['products'] ?? data['data'];
      } else {
        productData = result['products'];
      }

      if (productData is! List) {
        throw Exception(
          'Data produk tidak ditemukan dalam respons API.',
        );
      }

      if (!mounted) return;

      setState(() {
        farmerProducts = productData;
        isLoadingProducts = false;
        productError = null;
      });
    } catch (e) {
      debugPrint('ERROR PRODUK PETANI: $e');

      if (!mounted) return;

      setState(() {
        isLoadingProducts = false;
        productError = e.toString();
      });
    }
  }

  // =========================
  // REFRESH DATA
  // =========================

  Future<void> refreshData() async {
    await Future.wait([
      fetchFarmerOrders(),
      fetchFarmerProducts(),
      fetchFarmerSales(),
    ]);
  }

  // =========================
  // FORMAT RUPIAH
  // =========================

  String formatRupiah(dynamic value) {
    final number = double.tryParse(value.toString()) ?? 0;
    final formatted = number.toStringAsFixed(0);
    final result = StringBuffer();

    for (int i = 0; i < formatted.length; i++) {
      result.write(formatted[i]);

      final remaining = formatted.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        result.write('.');
      }
    }

    return 'Rp $result';
  }

  // =========================
  // STATUS PESANAN
  // =========================

  String formatStatus(dynamic value) {
    switch (value?.toString()) {
      case 'pending':
        return 'Menunggu';
      case 'confirmed':
        return 'Dikonfirmasi';
      case 'processing':
        return 'Diproses';
      case 'ready_for_pickup':
        return 'Siap Diambil';
      case 'shipped':
        return 'Dikirim';
      default:
        return value?.toString() ?? '-';
    }
  }

  Color statusColor(dynamic value) {
    switch (value?.toString()) {
      case 'pending':
        return Colors.orange;
      case 'confirmed':
        return Colors.blue;
      case 'processing':
        return Colors.deepPurple;
      case 'ready_for_pickup':
        return Colors.teal;
      case 'shipped':
        return Colors.indigo;
      default:
        return Colors.grey;
    }
  }

  // =========================
  // MAIN BUILD
  // =========================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: primaryGreen,
          onRefresh: refreshData,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 150),
            children: [
              buildHeader(),
              const SizedBox(height: 25),

              buildSalesCard(),
              const SizedBox(height: 28),

              buildFarmerOrders(),
              const SizedBox(height: 28),

              buildPromoBanner(),
              const SizedBox(height: 28),

              buildProductsSection(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
      bottomNavigationBar: buildBottomNavigation(),
    );
  }

  // =========================
  // HEADER
  // =========================

  Widget buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    RichText(
                      text: const TextSpan(
                        children: [
                          TextSpan(
                            text: 'Tani',
                            style: TextStyle(
                              color: Color(0xFF174D2A),
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextSpan(
                            text: 'Mart',
                            style: TextStyle(
                              color: Color(0xFFE28B1C),
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F7F1),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(
                        Icons.notifications_none_rounded,
                        color: primaryGreen,
                        size: 25,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  'Halo, $username!',
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: primaryGreen,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Kelola hasil panenmu hari ini.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================
  // CARD TOTAL PENJUALAN
  // =========================

  Widget buildSalesCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      height: 175,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        image: const DecorationImage(
          image: AssetImage('assets/bg penjualan.png'),
          fit: BoxFit.cover,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: primaryGreen.withOpacity(0.65),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.trending_up_rounded,
                  color: Colors.white,
                  size: 22,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Total Penjualan Bulan Ini',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ],
            ),
            const SizedBox(height: 18),

            Text(
              isLoadingSales ? 'Memuat...' : formatRupiah(totalPenjualan),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),

            const SizedBox(height: 5),
            const Text(
              'Ringkasan penjualan bulan ini',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildFarmerOrders() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Pesanan Terbaru',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: primaryGreen,
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const Pesanan_Farmer(),
                    ),
                  );
                },
                child: const Text(
                  'Lihat Semua',
                  style: TextStyle(
                    color: lightGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 13),

        if (isLoadingOrders)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(25),
              child: CircularProgressIndicator(
                color: primaryGreen,
              ),
            ),
          )
        else if (orderError != null)
          buildEmptyState(
            icon: Icons.wifi_off_outlined,
            title: 'Gagal memuat pesanan',
            subtitle: 'Tarik layar ke bawah untuk mencoba lagi.',
          )
        else if (farmerOrders.isEmpty)
          buildEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Belum ada pesanan',
            subtitle: 'Pesanan yang sedang diproses akan muncul di sini.',
          )
        else
          ...farmerOrders.map((order) {
            return buildOrderCard(order);
          }),
      ],
    );
  }

  Widget buildOrderCard(dynamic order) {
    final status = order['status'];
    final items = order['items'] is List ? order['items'] as List : [];
    final productCount = order['productCount'] ?? items.length;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borderGreen, width: 1.2),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F5ED),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: lightGreen,
              size: 27,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order['orderCode'] ?? 'Pesanan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: primaryGreen,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Pembeli: ${order['username'] ?? '-'}',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
                const SizedBox(height: 3),
                Text(
                  '$productCount produk dalam pesanan',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatRupiah(order['farmerSubtotal'] ?? 0),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: primaryGreen,
                ),
              ),
              const SizedBox(height: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor(status).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  formatStatus(status),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: statusColor(status),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 25,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFEEEEEE),
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 38,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: primaryGreen,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildPromoBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      height: 155,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Image.asset(
        'assets/iklan 4.png',
        fit: BoxFit.cover,
      ),
    );
  }

  Widget buildProductsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Produk Saya',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: primaryGreen,
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const Product_Farmer(),
                    ),
                  );
                },
                child: const Text(
                  'Lihat Semua',
                  style: TextStyle(
                    fontSize: 12,
                    color: lightGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),

          if (isLoadingProducts)
            const Center(
              child: CircularProgressIndicator(
                color: primaryGreen,
              ),
            )
          else if (productError != null)
            buildEmptyState(
              icon: Icons.wifi_off_outlined,
              title: 'Gagal memuat produk',
              subtitle: 'Tarik layar ke bawah untuk mencoba lagi.',
            )
          else if (farmerProducts.isEmpty)
            buildEmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Belum ada produk',
              subtitle: 'Produk yang kamu tambahkan akan muncul di sini.',
            )
          else
            ...farmerProducts.map((product) {
              return buildProductCard(product);
            }),
        ],
      ),
    );
  }

  Widget buildProductCard(dynamic product) {
    final imageUrl = product['imageUrl']?.toString() ?? '';
    final isPublished = product['status'] == 'published';

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: borderGreen,
          width: 1.2
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: imageUrl.isNotEmpty
                ? Image.network(
                    imageUrl,
                    width: 68,
                    height: 68,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) {
                      return productPlaceholder();
                    },
                  )
                : productPlaceholder(),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product['title'] ?? 'Tanpa nama',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: primaryGreen,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  formatRupiah(product['price'] ?? 0),
                  style: const TextStyle(
                    color: lightGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Stok: ${product['stock'] ?? 0} ${product['unit'] ?? ''}',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: isPublished
                  ? const Color(0xFFEAF4E6)
                  : const Color(0xFFFFF2E0),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              isPublished ? 'Aktif' : 'Nonaktif',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isPublished ? primaryGreen : Colors.orange,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget productPlaceholder() {
    return Container(
      width: 68,
      height: 68,
      color: const Color(0xFFF1F6ED),
      child: const Icon(
        Icons.eco_outlined,
        color: lightGreen,
        size: 30,
      ),
    );
  }

  Widget buildBottomNavigation() {
    return Container(
      padding: const EdgeInsets.fromLTRB(45, 0, 45, 45),
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 12,
          horizontal: 8,
        ),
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
              MaterialPageRoute(
                builder: (_) => const HomePage_Farmer(),
              ),
            );
            break;

          case 1:
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => const Product_Farmer(),
              ),
            );
            break;

          case 2:
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => const Pesanan_Farmer(),
              ),
            );
            break;

          case 3:
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => const Profile_Farmer(),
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
              ? primaryGreen
              : const Color(0xFFA8D68B),
          size: 21,
        ),
      ),
    );
  }
}
