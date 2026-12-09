import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tanimart_sas/pages/admin/beranda.dart';
import 'package:tanimart_sas/pages/admin/pengaturan.dart';
import 'package:tanimart_sas/pages/admin/produk.dart';

class Pengguna_Admin extends StatefulWidget {
  const Pengguna_Admin({super.key});

  @override
  State<Pengguna_Admin> createState() => _Pengguna_AdminState();
}

class _Pengguna_AdminState extends State<Pengguna_Admin> {
  static const String baseUrl = 'https://tanimart-be.vercel.app/api/v1';

  int selectedIndex = 1;
  bool isLoading = true;

  String selectedRole = 'Semua';

  final TextEditingController searchController = TextEditingController();

  List<Map<String, dynamic>> users = [];

  @override
  void initState() {
    super.initState();
    fetchUsers();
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
      throw Exception('Gagal mengambil data pengguna');
    }

    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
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

  // MENGAMBIL DATA PENGGUNA
  Future<void> fetchUsers() async {
    if (!mounted) return;

    setState(() => isLoading = true);

    try {
      final response = await fetchData('/users');
      final userData = extractList(response, 'users');

      if (!mounted) return;

      setState(() {
        users = userData;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat pengguna: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> deleteUser(Map<String, dynamic> user) async {
    final userId = user['id'];
    final userName = getUserName(user);

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ID pengguna tidak ditemukan')),
      );
      return;
    }

    // Konfirmasi sebelum menghapus
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Hapus Pengguna?',
            style: TextStyle(
              color: Color(0xFF174D2A),
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Apakah kamu yakin ingin menghapus akun "$userName"? '
            'Data yang dihapus tidak dapat dikembalikan.',
            style: const TextStyle(fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text(
                'Batal',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.isEmpty) {
        throw Exception('Token admin tidak ditemukan');
      }

      final response = await http.delete(
        Uri.parse('$baseUrl/users/$userId'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      debugPrint('DELETE STATUS: ${response.statusCode}');
      debugPrint('DELETE BODY: ${response.body}');

      if (response.statusCode == 200 ||
          response.statusCode == 204) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Akun $userName berhasil dihapus'),
            backgroundColor: const Color(0xFF174D2A),
          ),
        );

        await fetchUsers();
      } else {
        dynamic result;

        try {
          result = jsonDecode(utf8.decode(response.bodyBytes));
        } catch (_) {
          result = null;
        }

        throw Exception(
          result is Map
              ? result['message'] ?? 'Gagal menghapus pengguna'
              : 'Gagal menghapus pengguna (${response.statusCode})',
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus pengguna: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> showAddFarmer() async {
    final usernameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();

    bool isSubmitting = false;
    bool obscurePassword = true;

    try {
      final result = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogRouteContext) {
          return StatefulBuilder(
            builder: (dialogContext, setDialogState) {
              return AlertDialog(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
                title: const Text(
                  'Tambah Petani',
                  style: TextStyle(
                    color: Color(0xFF174D2A),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: usernameController,
                        decoration: const InputDecoration(
                          labelText: 'Username',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: passwordController,
                        obscureText: obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () {
                              setDialogState(() {
                                obscurePassword = !obscurePassword;
                              });
                            },
                            icon: Icon(
                              obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      Row(
                        children: const [
                          Icon(
                            Icons.agriculture,
                            color: Color(0xFF174D2A),
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Role Akun: Petani',
                            style: TextStyle(
                              color: Color(0xFF174D2A),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isSubmitting
                        ? null
                        : () => Navigator.pop(dialogRouteContext, false),
                    child: const Text('Batal'),
                  ),
                  ElevatedButton(
                    onPressed: isSubmitting
                        ? null
                        : () async {
                            final username = usernameController.text.trim();
                            final email = emailController.text.trim();
                            final password = passwordController.text.trim();

                            if (username.isEmpty ||
                                email.isEmpty ||
                                password.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Semua data wajib diisi!'),
                                ),
                              );
                              return;
                            }

                            if (!email.contains('@')) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Format email tidak valid!'),
                                ),
                              );
                              return;
                            }

                            if (password.length < 8) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Password minimal 8 karakter!',
                                  ),
                                ),
                              );
                              return;
                            }

                            setDialogState(() {
                              isSubmitting = true;
                            });

                            try {
                              final prefs =
                                  await SharedPreferences.getInstance();
                              final token = prefs.getString('token');

                              if (token == null || token.isEmpty) {
                                throw Exception('Token admin tidak ditemukan');
                              }

                              final response = await http.post(
                                Uri.parse('$baseUrl/farmer'),
                                headers: {
                                  'Content-Type': 'application/json',
                                  'Authorization': 'Bearer $token',
                                },
                                body: jsonEncode({
                                  'username': username,
                                  'email': email,
                                  'password': password,
                                }),
                              );

                              final body = utf8.decode(response.bodyBytes);

                              debugPrint('STATUS: ${response.statusCode}');
                              debugPrint('BODY: $body');

                              if (response.statusCode == 201) {
                                if (!dialogContext.mounted) return;

                                Navigator.pop(dialogRouteContext, true);
                              } else {
                                dynamic data;

                                try {
                                  data = jsonDecode(body);
                                } catch (_) {
                                  data = null;
                                }

                                throw Exception(
                                  data is Map
                                      ? data['message'] ?? body
                                      : body,
                                );
                              }
                            } catch (e) {
                              if (!dialogContext.mounted) return;

                              setDialogState(() {
                                isSubmitting = false;
                              });

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Gagal: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF174D2A),
                      foregroundColor: Colors.white,
                    ),
                    child: isSubmitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Simpan'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (result == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Akun petani berhasil dibuat!'),
            backgroundColor: Color(0xFF174D2A),
          ),
        );

        await fetchUsers();
      }
    } finally {
      usernameController.dispose();
      emailController.dispose();
      passwordController.dispose();
    }
  }

  // MENGAMBIL NAMA PENGGUNA
  String getUserName(Map<String, dynamic> user) {
    return (user['fullname'] ??
            user['fullName'] ??
            user['username'] ??
            user['name'] ??
            'Pengguna')
        .toString();
  }

  // MENGAMBIL ROLE PENGGUNA
  String getRoleName(dynamic roleId) {
    switch (roleId.toString()) {
      case '1':
        return 'Admin';
      case '2':
        return 'Petani';
      case '3':
        return 'Pembeli';
      default:
        return 'Pengguna';
    }
  }

  // FILTER PENGGUNA
  List<Map<String, dynamic>> get filteredUsers {
    return users.where((user) {
      final role = getRoleName(user['roleId'] ?? user['role_id']);

      final keyword = searchController.text.toLowerCase();

      final matchesRole = selectedRole == 'Semua' || role == selectedRole;

      final name = getUserName(user).toLowerCase();
      final email = (user['email'] ?? '').toString().toLowerCase();

      final matchesSearch = name.contains(keyword) || email.contains(keyword);

      return matchesRole && matchesSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6EE),
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: fetchUsers,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildHeader(),
                buildSearch(),
                buildRoleFilter(),
                buildUserTitle(),
                buildUserList(),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: showAddFarmer,
        backgroundColor: Color(0xFF9ACD32),
        elevation: 5,
        child: const Icon(Icons.person_add_alt_1, color: Color(0xFF174D2A)),
      ),
      bottomNavigationBar: buildBottomNavigation(),
    );
  }

  // HEADER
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
          image: AssetImage('assets/pengguna(2).png'),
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pengguna',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Kelola data pengguna',
                      style: TextStyle(color: Colors.white, fontSize: 12),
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
                      size: 24,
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
      offset: const Offset(0, -15),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          height: 45,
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
              hintText: 'Cari nama atau email',
              hintStyle: TextStyle(fontSize: 12),
              prefixIcon: Icon(
                Icons.search,
                color: Color(0xFF55715B),
                size: 19,
              ),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 13),
            ),
          ),
        ),
      ),
    );
  }

  // FILTER ROLE
  Widget buildRoleFilter() {
    final roles = ['Semua', 'Petani', 'Pembeli'];

    return Transform.translate(
      offset: const Offset(0, -5),
      child: SizedBox(
        height: 40,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: roles.length,
          itemBuilder: (context, index) {
            final role = roles[index];
            final isSelected = selectedRole == role;

            return GestureDetector(
              onTap: () {
                setState(() {
                  selectedRole = role;
                });
              },
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF174D2A) : Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF174D2A)
                        : const Color(0xFFD8DED5),
                  ),
                ),
                child: Text(
                  role,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : const Color(0xFF34563D),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // JUDUL DAFTAR PENGGUNA
  Widget buildUserTitle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Daftar Pengguna',
            style: TextStyle(
              color: Color(0xFF174D2A),
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            '${filteredUsers.length} pengguna',
            style: const TextStyle(color: Colors.grey, fontSize: 11),
          ),
        ],
      ),
    );
  }

  // DAFTAR PENGGUNA
  Widget buildUserList() {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFF174D2A)),
        ),
      );
    }

    if (filteredUsers.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.people_outline, size: 45, color: Colors.grey),
              SizedBox(height: 10),
              Text(
                'Belum ada pengguna',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: filteredUsers.map((user) {
          return buildUserCard(user);
        }).toList(),
      ),
    );
  }

  // KARTU PENGGUNA
  Widget buildUserCard(Map<String, dynamic> user) {
    final name = getUserName(user);
    final role = getRoleName(user['roleId'] ?? user['role_id']);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5EAE1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.045),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFFE8F2D8),
              shape: BoxShape.circle,
            ),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'U',
              style: const TextStyle(
                color: Color(0xFF4B762C),
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF244A2D),
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  role,
                  style: const TextStyle(color: Color(0xFF66776A), fontSize: 9),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          IconButton(
            onPressed: () => deleteUser(user), 
            icon: Icon(
              Icons.delete_outline_rounded,
              color: Colors.red,
              size: 19,
            ),
            tooltip: 'Hapus Pengguna',
            constraints: BoxConstraints(
              minHeight: 36,
              minWidth: 36
            ),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  // BOTTOM NAVIGATION
  Widget buildBottomNavigation() {
    return Container(
      margin: const EdgeInsets.fromLTRB(45, 0, 45, 45),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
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
              MaterialPageRoute(builder: (context) => const HomePage_Admin()),
            );
            break;

          case 1:
            break;

          case 2:
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const Produk_Admin()),
            );
            break;

          case 3:
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const Pengaturan()),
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
              ? const Color(0xFF174D2A)
              : const Color(0xFFA8D68B),
          size: 21,
        ),
      ),
    );
  }
}
