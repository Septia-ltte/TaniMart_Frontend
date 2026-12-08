
import 'package:flutter/material.dart';
import 'package:tanimart_sas/pages/admin/beranda.dart';
import 'package:tanimart_sas/pages/admin/pengguna.dart';
import 'package:tanimart_sas/pages/admin/produk.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tanimart_sas/pages/login.dart';

class Pengaturan extends StatefulWidget {
  const Pengaturan({super.key});

  @override
  State<Pengaturan> createState() => _PengaturanState();
}

class _PengaturanState extends State<Pengaturan> {
  static const Color primaryGreen = Color(0xFF174D2A);
  static const Color lightGreen = Color(0xFF4D922E);

  int selectedIndex = 3;

  Map<String, bool> permissions = {
    'Lihat data pengguna': true,
    'Ubah data pengguna': true,
    'Hapus pengguna': false,
    'Pantau produk': true,
    'Setujui / tolak produk': true,
    'Awasi aktivitas aplikasi': true,
    'Ekspor laporan': false,
  };

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('token');
    await prefs.remove('username');
    await prefs.remove('email');
    await prefs.remove('userId');
    await prefs.remove('role');

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginPage(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 160),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              buildHeader(),

              const SizedBox(height: 18),

              buildPermissionGroup(
                'PENGELOLAAN PENGGUNA',
                [
                  'Lihat data pengguna',
                  'Ubah data pengguna',
                  'Hapus pengguna',
                ],
                Icons.people_alt_outlined,
              ),

              buildPermissionGroup(
                'PENGELOLAAN PRODUK',
                [
                  'Pantau produk',
                  'Setujui / tolak produk',
                ],
                Icons.inventory_2_outlined,
              ),

              buildPermissionGroup(
                'AKTIVITAS APLIKASI',
                [
                  'Awasi aktivitas aplikasi',
                  'Ekspor laporan',
                ],
                Icons.analytics_outlined,
              ),

              buildSaveButton(),
              buildLogoutButton(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: buildBottomNavigation(),
    );
  }

  // HEADER
  Widget buildHeader() {
    return Container(
      height: 190,
      width: double.infinity,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        image: DecorationImage(
          image: AssetImage('assets/aktivitas aplikasi.jpg'),
          fit: BoxFit.cover,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 28, 22, 20),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(28),
            bottomRight: Radius.circular(28),
          ),
          gradient: LinearGradient(
            colors: [
              primaryGreen.withOpacity(0.88),
              primaryGreen.withOpacity(0.55),
              primaryGreen.withOpacity(0.15),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 5),
                Text(
                  'Pengaturan Admin',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 7),
                Text(
                  'Atur hak akses dan perizinan aplikasi',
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
                  color: primaryGreen,
                  size: 24,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // KELOMPOK HAK AKSES
  Widget buildPermissionGroup(
    String title,
    List<String> items,
    IconData icon,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 3, bottom: 10),
            child: Row(
              children: [
                Icon(icon, color: lightGreen, size: 19),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: primaryGreen,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFE8EDE7),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.035),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: List.generate(items.length, (index) {
                final item = items[index];

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 5,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF34483A),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Switch(
                            value: permissions[item] ?? false,
                            onChanged: (value) {
                              setState(() {
                                permissions[item] = value;
                              });
                            },
                            activeColor: Colors.white,
                            activeTrackColor: lightGreen,
                            inactiveThumbColor: Colors.white,
                            inactiveTrackColor: const Color(0xFFD5DAD3),
                            trackOutlineColor:
                                WidgetStateProperty.all(
                              Colors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (index != items.length - 1)
                      const Divider(
                        height: 1,
                        thickness: 0.6,
                        indent: 15,
                        endIndent: 15,
                        color: Color(0xFFEDEFEA),
                      ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  // TOMBOL SIMPAN
  Widget buildSaveButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Perubahan hak akses berhasil disimpan'),
                backgroundColor: primaryGreen,
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryGreen,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
          ),
          child: const Text(
            'Simpan Perubahan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget buildLogoutButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
      child: SizedBox(
        width: double.infinity,
        height: 46,
        child: OutlinedButton.icon(
          onPressed: logout,
          icon: const Icon(Icons.logout_rounded),
          label: const Text(
            'Keluar dari Akun',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.red.shade700,
            side: BorderSide(color: Colors.red.shade200),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
          ),
        ),
      ),
    );
  }

  // BOTTOM NAVIGATION
  Widget buildBottomNavigation() {
    return Container(
      margin: const EdgeInsets.fromLTRB(45, 0, 45, 35),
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
        width: 42,
        height: 42,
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
          size: 22,
        ),
      ),
    );
  }
}
