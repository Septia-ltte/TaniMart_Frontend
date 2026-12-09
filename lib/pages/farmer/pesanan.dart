
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tanimart_sas/pages/farmer/beranda.dart';
import 'package:tanimart_sas/pages/farmer/detailPesanan.dart';
import 'package:tanimart_sas/pages/farmer/product.dart';
import 'package:tanimart_sas/pages/farmer/profile.dart';

class Pesanan_Farmer extends StatefulWidget {
  const Pesanan_Farmer({super.key});

  @override
  State<Pesanan_Farmer> createState() => _Pesanan_FarmerState();
}

class _Pesanan_FarmerState extends State<Pesanan_Farmer> {
  int selectedIndex = 2;
  int selectedCategory = 0;

  static const Color primaryGreen = Color(0xFF174D2A);
  static const Color lightGreen = Color(0xFF59834A);
  static const Color borderGreen = Color(0xFFDCE7DA);

  final String baseUrl = 'https://tanimart-be.vercel.app/api/v1';

  List<dynamic> orders = [];
  bool isLoading = true;
  String? errorMessage;

  final List<String> categories = [
    'Semua',
    'Diproses',
    'Selesai',
  ];

  @override
  void initState() {
    super.initState();
    fetchOrders();
  }

  Future<void> fetchOrders() async {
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

      final body = utf8.decode(response.bodyBytes);

      if (response.statusCode != 200) {
        throw Exception('Gagal mengambil pesanan: ${response.statusCode}');
      }

      final result = jsonDecode(body);

      if (!mounted) return;

      setState(() {
        orders = result['data'] ?? [];
        isLoading = false;
        errorMessage = null;
      });
    } catch (e) {
      debugPrint('Error pesanan farmer: $e');

      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  List<dynamic> get filteredOrders {
    if (selectedCategory == 1) {
      return orders.where((order) {
        final status = order['status']?.toString();
        return [
          'pending',
          'confirmed',
          'processing',
          'ready_for_pickup',
          'shipped',
        ].contains(status);
      }).toList();
    }

    if (selectedCategory == 2) {
      return orders.where((order) {
        return order['status'] == 'completed';
      }).toList();
    }

    return orders;
  }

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
      case 'completed':
        return 'Selesai';
      case 'cancelled':
        return 'Dibatalkan';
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
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false,
        title: const Text(
          'Pesanan',
          style: TextStyle(
            color: primaryGreen,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            buildCategories(),
            Expanded(
              child: RefreshIndicator(
                color: primaryGreen,
                onRefresh: fetchOrders,
                child: buildOrderList(),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: buildBottomNavigation(),
    );
  }

  Widget buildCategories() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 15),
      child: Row(
        children: List.generate(categories.length, (index) {
          final selected = selectedCategory == index;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  selectedCategory = index;
                });
              },
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: selected
                      ? primaryGreen
                      : const Color(0xFFF3F7F1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected ? primaryGreen : borderGreen,
                  ),
                ),
                child: Center(
                  child: Text(
                    categories[index],
                    style: TextStyle(
                      color: selected ? Colors.white : primaryGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget buildOrderList() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: primaryGreen),
      );
    }

    if (errorMessage != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 100),
          Icon(Icons.wifi_off_outlined, size: 45, color: Colors.grey),
          SizedBox(height: 12),
          Center(child: Text('Gagal memuat pesanan')),
          Center(child: Text('Tarik layar ke bawah untuk mencoba lagi')),
        ],
      );
    }

    final data = filteredOrders;

    if (data.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 100),
          const Icon(
            Icons.receipt_long_outlined,
            size: 48,
            color: Colors.grey,
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              selectedCategory == 0
                  ? 'Belum ada pesanan'
                  : selectedCategory == 1
                      ? 'Belum ada pesanan diproses'
                      : 'Belum ada pesanan selesai',
              style: const TextStyle(
                color: primaryGreen,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 5, 20, 150),
      itemCount: data.length,
      itemBuilder: (context, index) {
        return buildOrderCard(data[index]);
      },
    );
  }

  Widget buildOrderCard(dynamic order) {
    final status = order['status'];
    final items = order['items'] is List ? order['items'] as List : [];
    final productCount = order['productCount'] ?? items.length;

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => Detail_Pesanan(
              order: Map<String, dynamic>.from(order),
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(15),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: borderGreen, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F5ED),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.receipt_long_rounded,
                color: lightGreen,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order['orderCode'] ?? 'Pesanan',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${order['username'] ?? '-'} • $productCount produk',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.grey,
                    ),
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
                    color: primaryGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor(status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    formatStatus(status),
                    style: TextStyle(
                      color: statusColor(status),
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 5),
            const Icon(
              Icons.chevron_right_rounded,
              color: Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  Widget buildOrderItem(dynamic item) {
    final imageUrl = item['imageUrl']?.toString() ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: imageUrl.isNotEmpty
                ? Image.network(
                    imageUrl,
                    width: 52,
                    height: 52,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => productPlaceholder(),
                  )
                : productPlaceholder(),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['productName'] ?? 'Produk',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: primaryGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Jumlah: ${item['quantity'] ?? 0}',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formatRupiah(item['subtotal'] ?? 0),
            style: const TextStyle(
              color: primaryGreen,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget productPlaceholder() {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: const Color(0xFFF0F5ED),
        borderRadius: BorderRadius.circular(9),
      ),
      child: const Icon(
        Icons.eco_outlined,
        color: lightGreen,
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

        Widget page;

        switch (index) {
          case 0:
            page = const HomePage_Farmer();
            break;
          case 1:
            page = const Product_Farmer();
            break;
          case 2:
            page = const Pesanan_Farmer();
            break;
          default:
            page = const Profile_Farmer();
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => page),
        );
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
