
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tanimart_sas/pages/users/beranda.dart';
import 'package:tanimart_sas/pages/users/cart.dart';
import 'package:tanimart_sas/pages/users/detailPesanan.dart';
import 'package:tanimart_sas/pages/users/explore.dart';
import 'package:tanimart_sas/pages/users/profile.dart';

class Orders_Users extends StatefulWidget {
  const Orders_Users({super.key});

  @override
  State<Orders_Users> createState() => _Orders_UsersState();
}

class _Orders_UsersState extends State<Orders_Users>
  with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  int selectedIndex = 3;

  static const String baseUrl = 'https://tanimart-be.vercel.app/api/v1';

  static const Color primaryGreen = Color(0xFF174D2A);
  static const Color lightGreen = Color(0xFF59834A);
  static const Color borderGreen = Color(0xFFDCE7DA);
  static const Color backgroundColor = Color(0xFFF6F8F4);

  late TabController _tabController;

  List<dynamic> orders = [];

  bool isLoading = true;
  bool isFetchingOrders = false;
  String? errorMessage;

  final List<String> tabs = [
    'Semua',
    'Diproses',
    'Dikirim',
    'Selesai',
    'Dibatalkan'
  ];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _tabController = TabController(
      length: tabs.length,
      vsync: this,
    );

    fetchOrders();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }

  // =========================
  // DETEKSI KEMBALI KE APLIKASI
  // =========================

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      fetchOrders();
    }
  }

  // =========================
  // FETCH PESANAN
  // =========================
  Future<void> fetchOrders() async {
    if (isFetchingOrders) return;

    isFetchingOrders = true;

    // Kalau sudah ada data, jangan tampilkan loading satu layar.
    if (mounted && orders.isEmpty) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    } else if (mounted) {
      setState(() {
        errorMessage = null;
      });
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      Future<List<dynamic>> requestOrders() async {
        final response = await http.get(
          Uri.parse('$baseUrl/orders/my'),
          headers: {
            'Content-Type': 'application/json',
            if (token != null) 'Authorization': 'Bearer $token',
          },
        );

        final result = jsonDecode(response.body);

        if (response.statusCode != 200 ||
            result is! Map ||
            result['success'] != true) {
          throw Exception(
            result is Map
                ? result['message'] ?? 'Gagal mengambil pesanan'
                : 'Gagal mengambil pesanan',
          );
        }

        final data = result['data'] ?? result['orders'];

        return data is List ? data : [];
      }

      // 1. Ambil daftar pesanan.
      final currentOrders = await requestOrders();

      // 2. Cari pesanan yang pembayarannya masih pending.
      final pendingOrders = currentOrders.where((item) {
        if (item is! Map) return false;

        final order = Map<String, dynamic>.from(item);

        return getPaymentStatus(order) == 'pending' &&
            getOrderCode(order) != '-';
      }).toList();

      // 3. Cek pembayaran secara bersamaan, bukan satu per satu.
      if (pendingOrders.isNotEmpty) {
        await Future.wait(
          pendingOrders.map((item) async {
            final order = Map<String, dynamic>.from(item);
            final orderCode = getOrderCode(order);

            try {
              await CartApi.checkPaymentStatus(orderCode);
            } catch (e) {
              debugPrint(
                'Gagal mengecek pembayaran $orderCode: $e',
              );
            }
          }),
        );

        // 4. Ambil ulang data hanya jika ada pembayaran pending.
        final latestOrders = await requestOrders();

        if (!mounted) return;

        setState(() {
          orders = latestOrders;
          isLoading = false;
          errorMessage = null;
        });
      } else {
        // Tidak perlu request kedua jika tidak ada pembayaran pending.
        if (!mounted) return;

        setState(() {
          orders = currentOrders;
          isLoading = false;
          errorMessage = null;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e
            .toString()
            .replaceFirst('Exception: ', '');
        isLoading = false;
      });
    } finally {
      isFetchingOrders = false;
    }
  }

  // =========================
  // DATA PESANAN
  // =========================

  List<dynamic> getItems(Map<String, dynamic> order) {
    final items =
        order['items'] ??
        order['orderItems'] ??
        order['order_items'];

    return items is List ? items : [];
  }

  String getPaymentStatus(Map<String, dynamic> order) {
    return (order['paymentStatus'] ??
            order['payment_status'] ??
            '')
        .toString()
        .toLowerCase();
  }

  String getOrderStatus(Map<String, dynamic> order) {
    return (order['status'] ?? 'pending')
        .toString()
        .toLowerCase();
  }

  String getOrderCode(Map<String, dynamic> order) {
    return (
      order['orderCode'] ??
      order['order_code'] ??
      order['id'] ??
      '-'
    ).toString();
  }

  String getOrderDate(Map<String, dynamic> order) {
    final value =
        order['orderDate'] ??
        order['order_date'] ??
        order['createdAt'] ??
        order['created_at'];

    if (value == null) return '-';

    try {
      final date = DateTime.parse(value.toString()).toLocal();

      return '${date.day.toString().padLeft(2, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.year}';
    } catch (_) {
      return value.toString();
    }
  }

  double getOrderTotal(Map<String, dynamic> order) {
    final value =
        order['totalPrice'] ??
        order['total_price'] ??
        0;

    return double.tryParse(value.toString()) ?? 0;
  }

  String formatRupiah(dynamic value) {
    final number = double.tryParse(value.toString()) ?? 0;

    final formatted = number.toInt().toString();

    final result = formatted.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );

    return 'Rp$result';
  }

  // =========================
  // FORMAT STATUS
  // =========================

  String formatStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Menunggu Pembayaran';

      case 'confirmed':
        return 'Pesanan Dikonfirmasi';

      case 'processing':
        return 'Sedang Diproses';

      case 'ready_for_pickup':
        return 'Siap Diambil';

      case 'shipped':
        return 'Dalam Pengiriman';

      case 'completed':
        return 'Pesanan Selesai';

      case 'cancelled':
        return 'Dibatalkan';

      default:
        return status.replaceAll('_', ' ');
    }
  }

  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;

      case 'confirmed':
      case 'processing':
        return Colors.blue;

      case 'ready_for_pickup':
        return Colors.deepPurple;

      case 'shipped':
        return lightGreen;

      case 'completed':
        return Colors.green;

      case 'cancelled':
        return Colors.red;

      default:
        return Colors.grey;
    }
  }

  // =========================
  // FILTER PESANAN
  // =========================

  List<dynamic> getFilteredOrders(int index) {
    if (index == 0) {
      return orders;
    }

    if (index == 1) {
      return orders.where((order) {
        final status = getOrderStatus(
          Map<String, dynamic>.from(order),
        );

        return [
          'pending',
          'confirmed',
          'processing',
          'ready_for_pickup',
        ].contains(status);
      }).toList();
    }

    if (index == 2) {
      return orders.where((order) {
        final status = getOrderStatus(
          Map<String, dynamic>.from(order),
        );

        return status == 'shipped';
      }).toList();
    }

    if (index == 3) {
      return orders.where((order) {
        final status = getOrderStatus(
          Map<String, dynamic>.from(order),
        );

        return status == 'completed';
      }).toList();
    }

    return orders.where((order) {
      final status = getOrderStatus(
        Map<String, dynamic>.from(order),
      );

      return status == 'cancelled';
    }).toList();
  }

  // =========================
  // DETAIL PESANAN
  // =========================

  Future<void> showOrderDetail(
    Map<String, dynamic> order,
  ) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => DetailPesanan_Users(
          order: order,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await fetchOrders();
    }
  }

  // =========================
  // CARD PESANAN
  // =========================

  Widget buildOrderCard(Map<String, dynamic> order) {
    final status = getOrderStatus(order);
    final statusColor = getStatusColor(status);
    final items = getItems(order);

    final firstItem =
        items.isNotEmpty && items.first is Map
            ? Map<String, dynamic>.from(items.first)
            : <String, dynamic>{};

    final productName = (
      firstItem['productName'] ??
      firstItem['product_name'] ??
      firstItem['title'] ??
      'Produk'
    ).toString();

    final imageUrl = (
      firstItem['imageUrl'] ??
      firstItem['image_url'] ??
      ''
    ).toString();

    final totalItems = items.fold<int>(0, (sum, item) {
      if (item is! Map) return sum;

      final quantity = int.tryParse(
            (item['quantity'] ?? 0).toString(),
          ) ??
          0;

      return sum + quantity;
    });

    return InkWell(
      onTap: () => showOrderDetail(order),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderGreen),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // KODE DAN STATUS
            Row(
              children: [
                const Icon(
                  Icons.receipt_long,
                  color: primaryGreen,
                  size: 18,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Pesanan #${getOrderCode(order)}',
                    style: const TextStyle(
                      color: primaryGreen,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    formatStatus(status),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(color: borderGreen),
            const SizedBox(height: 10),

            // PRODUK
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: imageUrl.isNotEmpty
                      ? Image.network(
                          imageUrl,
                          width: 75,
                          height: 75,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) {
                            return productPlaceholder();
                          },
                        )
                      : productPlaceholder(),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        productName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${items.length} jenis produk • $totalItems item',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        getOrderDate(order),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(color: borderGreen),

            // TOTAL DAN DETAIL
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Pembayaran',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatRupiah(getOrderTotal(order)),
                        style: const TextStyle(
                          color: primaryGreen,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: primaryGreen,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Row(
                    children: [
                      Text(
                        'Detail Pesanan',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: 5),
                      Icon(
                        Icons.arrow_forward_ios,
                        color: Colors.white,
                        size: 11,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // =========================
  // PLACEHOLDER PRODUK
  // =========================

  Widget productPlaceholder() {
    return Container(
      width: 75,
      height: 75,
      decoration: BoxDecoration(
        color: const Color(0xFFEAF1E6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(
        Icons.eco_outlined,
        color: lightGreen,
        size: 35,
      ),
    );
  }

  // =========================
  // EMPTY STATE
  // =========================

  Widget buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(25),
              decoration: const BoxDecoration(
                color: Color(0xFFEAF1E6),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.receipt_long_outlined,
                size: 55,
                color: lightGreen,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Belum Ada Pesanan',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
                color: primaryGreen,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Pesanan yang kamu buat akan muncul di halaman ini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================
  // BUILD
  // =========================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Pesanan Saya',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: isFetchingOrders ? null : fetchOrders,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],

        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelPadding: const EdgeInsets.symmetric(
            horizontal: 16,
          ),
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
          tabs: tabs.map((tab) {
            return Tab(text: tab);
          }).toList(),
        ),

      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: primaryGreen,
              ),
            )
          : errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.wifi_off_outlined,
                          color: Colors.grey,
                          size: 50,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: fetchOrders,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Coba Lagi'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryGreen,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: List.generate(tabs.length, (index) {
                    final filteredOrders =
                        getFilteredOrders(index);

                    if (filteredOrders.isEmpty) {
                      return buildEmptyState();
                    }

                    return RefreshIndicator(
                      color: primaryGreen,
                      onRefresh: fetchOrders,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filteredOrders.length,
                        itemBuilder: (context, itemIndex) {
                          final order =
                              Map<String, dynamic>.from(
                            filteredOrders[itemIndex],
                          );

                          return buildOrderCard(order);
                        },
                      ),
                    );
                  }),
                ),
      bottomNavigationBar: buildBottomNavigation(),
    );
  }

  // =========================
  // BOTTOM NAVIGATION
  // =========================

  Widget buildBottomNavigation() {
    return Container(
      margin: const EdgeInsets.fromLTRB(40, 0, 40, 40),
      padding: const EdgeInsets.symmetric(
        vertical: 12,
        horizontal: 8,
      ),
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
          navItem(Icons.explore_outlined, 1),
          navItem(Icons.shopping_cart_outlined, 2),
          navItem(Icons.list_alt_rounded, 3),
          navItem(Icons.person_outline_sharp, 4),
        ],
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
                builder: (context) => const HomePage(),
              ),
            );
            break;

          case 1:
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const Explore_Users(),
              ),
            );
            break;

          case 2:
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const Cart_Users(),
              ),
            );
            break;

          case 3:
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const Orders_Users(),
              ),
            );
            break;

          case 4:
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const Profile_Users(),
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
              : lightGreen,
          size: 21,
        ),
      ),
    );
  }
}
