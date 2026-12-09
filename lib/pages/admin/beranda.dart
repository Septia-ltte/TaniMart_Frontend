
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tanimart_sas/pages/admin/pengaturan.dart';
import 'package:tanimart_sas/pages/admin/pengguna.dart';
import 'package:tanimart_sas/pages/admin/produk.dart';

class HomePage_Admin extends StatefulWidget {
  const HomePage_Admin({super.key});

  @override
  State<HomePage_Admin> createState() => _HomePage_AdminState();
}

class _HomePage_AdminState extends State<HomePage_Admin> {
  static const String baseUrl = 'https://tanimart-be.vercel.app/api/v1';

  static const Color primaryGreen = Color(0xFF174D2A);
  static const Color lightGreen = Color(0xFF4D922E);
  static const Color borderGreen = Color(0xFFDCE7DA);

  int selectedIndex = 0;
  bool isLoading = true;

  String username = '';

  int totalUsers = 0;
  int totalProducts = 0;
  int totalOrders = 0;

  List<Map<String, dynamic>> activities = [];

  @override
  void initState() {
    super.initState();
    loadUsername();
    fetchDashboard();
  }

  // MENGAMBIL USERNAME
  Future<void> loadUsername() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      username = prefs.getString('username') ?? '';
    });
  }

  // MENGAMBIL DATA API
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

  // MENGAMBIL DATA DASHBOARD
  Future<void> fetchDashboard() async {
    if (mounted) {
      setState(() => isLoading = true);
    }

    try {
      final results = await Future.wait([
        fetchData('/users'),
        fetchData('/farmer'),
        fetchData('/posts'),
        fetchData('/orders'),
      ]);

      final allusers = extractList(results[0], 'users');
      final farmers = extractList(results[1], 'farmers');
      final products = extractList(results[2], 'products');
      final orders = extractList(results[3], 'orders');

      final users = allusers.where((user) {
        return user['roleId'].toString() == '3';
      }).toList();

      final recentActivities = <Map<String, dynamic>>[];

      // AKTIVITAS PETANI
      for (final farmer in farmers) {
        recentActivities.add({
          'title': 'Petani baru bergabung',
          'subtitle':
              farmer['username'] ??
              farmer['name'] ??
              farmer['email'] ??
              'Petani baru',
          'date': farmer['createdAt'] ?? farmer['created_at'],
          'type': 'user',
        });
      }

      // AKTIVITAS PENGGUNA
      for (final user in users) {
        recentActivities.add({
          'title': 'Pengguna baru bergabung',
          'subtitle':
              user['username'] ??
              user['name'] ??
              user['email'] ??
              'Pengguna baru',
          'date': user['createdAt'] ?? user['created_at'],
          'type': 'user',
        });
      }

      // AKTIVITAS PRODUK
      for (final product in products) {
        recentActivities.add({
          'title': 'Produk baru ditambahkan',
          'subtitle': product['title'] ?? 'Produk baru',
          'date': product['createdAt'] ?? product['created_at'],
          'type': 'product',
        });
      }

      // AKTIVITAS PESANAN
      for (final order in orders) {
        recentActivities.add({
          'title': 'Pesanan baru masuk',
          'subtitle': 'Pesanan #${order['id'] ?? '-'}',
          'date': order['createdAt'] ?? order['created_at'],
          'type': 'order',
        });
      }

      // URUTKAN AKTIVITAS TERBARU
      recentActivities.sort((a, b) {
        final dateA = DateTime.tryParse(a['date']?.toString() ?? '');
        final dateB = DateTime.tryParse(b['date']?.toString() ?? '');

        if (dateA == null && dateB == null) return 0;
        if (dateA == null) return 1;
        if (dateB == null) return -1;

        return dateB.compareTo(dateA);
      });

      if (!mounted) return;

      setState(() {
        totalUsers = allusers.length;
        totalProducts = products.length;
        totalOrders = orders.length;
        activities = recentActivities.take(5).toList();
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat dashboard: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // FORMAT TANGGAL
  String formatDate(dynamic value) {
    if (value == null) return 'Tanggal tidak tersedia';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return 'Tanggal tidak tersedia';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  // FORMAT ANGKA
  String formatNumber(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: fetchDashboard,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildHeader(),
                buildStatistics(),
                buildQuickManagement(),
                buildActivities(),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: buildBottomNavigation(),
    );
  }

  // HEADER
  Widget buildHeader() {
    return Container(
      height: 265,
      width: double.infinity,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        image: DecorationImage(
          image: AssetImage('assets/admin bg.png'),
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
              Colors.black.withOpacity(0.45),
              Colors.transparent,
              Colors.black.withOpacity(0.35),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Colors.white,
                  radius: 22,
                  child: Text(
                    'A',
                    style: TextStyle(
                      color: Color(0xFF26723B),
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Selamat datang,',
                        style: TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        username,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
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
                      color: primaryGreen,
                      size: 25,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Transform.translate(
              offset: const Offset(0, -25),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Dukung Petani, Sehatkan Negeri!',
                  style: TextStyle(
                    color: primaryGreen,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // STATISTIK
  Widget buildStatistics() {
    return Transform.translate(
      offset: const Offset(0, -30),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 17),
        child: Row(
          children: [
            Expanded(
              child: statCard(
                'Pengguna',
                totalUsers,
                Icons.people_outline,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: statCard(
                'Produk',
                totalProducts,
                Icons.inventory_2_outlined,
                Colors.green,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: statCard(
                'Pesanan',
                totalOrders,
                Icons.shopping_bag_outlined,
                Colors.orange,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // CARD STATISTIK
  Widget statCard(
    String title,
    int value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: borderGreen,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: primaryGreen.withOpacity(0.045),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 7),
          Text(
            title,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            isLoading ? '...' : formatNumber(value),
            style: const TextStyle(
              color: primaryGreen,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // KELOLA CEPAT
  Widget buildQuickManagement() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kelola Cepat',
            style: TextStyle(
              color: primaryGreen,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: managementCard(
                  'Pengguna',
                  'Petani & pembeli',
                  'assets/pengguna.png',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: managementCard(
                  'Produk',
                  'Pantau stok',
                  'assets/produk box.png',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: managementCard(
                  'Aktivitas',
                  'Log aplikasi',
                  'assets/aktivitas aplikasi.jpg',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // CARD KELOLA CEPAT
  Widget managementCard(
    String title,
    String subtitle,
    String imagePath,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: borderGreen,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: primaryGreen.withOpacity(0.045),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(16),
            ),
            child: Image.asset(
              imagePath,
              height: 92,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 92,
                  width: double.infinity,
                  color: const Color(0xFFE7EFDF),
                  child: const Icon(
                    Icons.image_outlined,
                    color: Color(0xFF59834A),
                    size: 30,
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 9, 6, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: primaryGreen,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 9,
                    color: Colors.grey,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // AKTIVITAS TERBARU
  Widget buildActivities() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 5, 18, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Aktivitas Terbaru',
            style: TextStyle(
              color: primaryGreen,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),

          if (isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            )
          else if (activities.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: borderGreen,
                  width: 1.2,
                ),
              ),
              child: const Text(
                'Belum ada aktivitas terbaru.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            )
          else
            ...activities.map((activity) {
              final type = activity['type'];

              final icon = type == 'user'
                  ? Icons.person_add_alt_1
                  : type == 'product'
                      ? Icons.inventory_2_outlined
                      : Icons.shopping_cart_outlined;

              final color = type == 'user'
                  ? Colors.blue
                  : type == 'product'
                      ? Colors.green
                      : Colors.orange;

              final bgColor = type == 'user'
                  ? const Color(0xFFE5EFFD)
                  : type == 'product'
                      ? const Color(0xFFE7F1DF)
                      : const Color(0xFFFFF0DB);

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: borderGreen,
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: primaryGreen.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 43,
                      height: 43,
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        icon,
                        color: color,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activity['title'] ?? '',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: primaryGreen,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${activity['subtitle'] ?? ''} • '
                            '${formatDate(activity['date'])}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.grey,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.circle,
                      color: Color(0xFF328044),
                      size: 8,
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  // BOTTOM NAVIGATION
  Widget buildBottomNavigation() {
    return Container(
      margin: const EdgeInsets.fromLTRB(45, 0, 45, 45),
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
          navItem(Icons.people_outline, 1),
          navItem(Icons.inventory_2_outlined, 2),
          navItem(Icons.shield_outlined, 3),
        ],
      ),
    );
  }

  Widget navItem(IconData icon, int index) {
    return InkWell(
      onTap: () {
        if (selectedIndex == index) return;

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
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const Produk_Admin(),
              ),
            );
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
              ? primaryGreen
              : const Color(0xFFA8D68B),
          size: 21,
        ),
      ),
    );
  }
}
