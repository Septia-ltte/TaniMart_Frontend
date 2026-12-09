
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tanimart_sas/pages/users/explore.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:tanimart_sas/models/posts.model.dart';
import 'package:tanimart_sas/pages/users/beranda.dart';
import 'package:tanimart_sas/pages/users/detail.dart';
import 'package:tanimart_sas/pages/users/orders.dart';
import 'package:tanimart_sas/pages/users/profile.dart';

class CartApi {
  static const String baseUrl = 'https://tanimart-be.vercel.app/api/v1';

  static Future<Map<String, String>> headers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${token ?? ''}',
    };
  }

  // Mengambil keranjang
  static Future<Map<String, dynamic>> getCart() async {
    final response = await http.get(
      Uri.parse('$baseUrl/cart'),
      headers: await headers(),
    );

    final result = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(result['message'] ?? 'Gagal mengambil keranjang');
    }

    return Map<String, dynamic>.from(result['data']);
  }

  // Mengambil detail produk berdasarkan ID produk
  static Future<Post> getProduct(int productId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/posts/$productId'),
      headers: await headers(),
    );

    final result = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(
        result['message'] ?? 'Gagal mengambil detail produk',
      );
    }

    final data = result['data'];

    // Mengantisipasi respons data.product
    final productData =
        data is Map && data['product'] is Map
            ? data['product']
            : data;

    return Post.fromJson(
      Map<String, dynamic>.from(productData),
    );
  }

  // Menambahkan produk
  static Future<void> add(int productId, {int quantity = 1}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/cart'),
      headers: await headers(),
      body: jsonEncode({
        'productId': productId,
        'quantity': quantity,
      }),
    );

    final result = jsonDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(result['message'] ?? 'Gagal menambahkan produk');
    }
  }

  // Mengubah quantity
  static Future<void> updateQuantity(int id, int quantity) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/cart/$id'),
      headers: await headers(),
      body: jsonEncode({'quantity': quantity}),
    );

    final result = jsonDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(result['message'] ?? 'Gagal mengubah jumlah');
    }
  }

  // Menghapus produk
  static Future<void> remove(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/cart/$id'),
      headers: await headers(),
    );

    final result = jsonDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(result['message'] ?? 'Gagal menghapus produk');
    }
  }

  // Checkout produk yang dipilih
  static Future<Map<String, dynamic>> checkoutCart({
    required List<int> cartItemIds,
    required String deliveryAddress,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/orders/checkout'),
      headers: await headers(),
      body: jsonEncode({
        'cartItemIds': cartItemIds,
        'deliveryAddress': deliveryAddress,
      }),
    );

    final result = jsonDecode(response.body);

    if (response.statusCode != 201 || result['success'] != true) {
      throw Exception(result['message'] ?? 'Checkout gagal');
    }

    return Map<String, dynamic>.from(result['data']);
  }

  // Checkout langsung dari detail produk
  static Future<Map<String, dynamic>> checkoutDirect({
    required int productId,
    required int quantity,
    required String deliveryAddress,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/orders/checkout-direct'),
      headers: await headers(),
      body: jsonEncode({
        'productId': productId,
        'quantity': quantity,
        'deliveryAddress': deliveryAddress,
      }),
    );

    final result = jsonDecode(response.body);

    if (response.statusCode != 201 || result['success'] != true) {
      throw Exception(result['message'] ?? 'Checkout gagal');
    }

    return Map<String, dynamic>.from(result['data']);
  }

    // Mengecek status pembayaran ke Midtrans melalui backend
  static Future<Map<String, dynamic>> checkPaymentStatus(
    String orderCode,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/payments/check-status/$orderCode'),
      headers: await headers(),
    );

    final result = jsonDecode(response.body);

    if (response.statusCode != 200 || result['success'] != true) {
      throw Exception(
        result['message'] ?? 'Gagal mengecek status pembayaran',
      );
    }

    return Map<String, dynamic>.from(result['data']);
}
}


class AddressDialog extends StatefulWidget {
  const AddressDialog({super.key});

  @override
  State<AddressDialog> createState() => _AddressDialogState();
}

class _AddressDialogState extends State<AddressDialog> {
  final TextEditingController addressController =
      TextEditingController();

  @override
  void dispose() {
    addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Alamat Pengiriman',
        style: TextStyle(
          color: Color(0xFF174D2A),
          fontWeight: FontWeight.bold,
        ),
      ),
      content: TextField(
        controller: addressController,
        maxLines: 3,
        decoration: InputDecoration(
          hintText: 'Masukkan alamat lengkap pengiriman',
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },
          child: const Text('Batal'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF174D2A),
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            final address = addressController.text.trim();

            if (address.isEmpty) {
              return;
            }

            Navigator.pop(context, address);
          },
          child: const Text('Lanjutkan'),
        ),
      ],
    );
  }
}


class Cart_Users extends StatefulWidget {
  const Cart_Users({super.key});

  @override
  State<Cart_Users> createState() => _Cart_UsersState();
}

class _Cart_UsersState extends State<Cart_Users> {
  int selectedIndex = 2;

  static const Color primaryGreen = Color(0xFF174D2A);
  static const Color lightGreen = Color(0xFFA8D68B);

  List<Map<String, dynamic>> items = [];
  final Set<int> selectedItems = {};

  bool isLoading = true;
  bool isProcessing = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchCart();
  }

  // Mengambil data keranjang dari backend
  Future<void> fetchCart() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await CartApi.getCart();

      final List<dynamic> responseItems = data['items'] ?? [];

      if (!mounted) return;

      setState(() {
        items = responseItems.map((item) {
          return Map<String, dynamic>.from(item);
        }).toList();

        selectedItems.removeWhere(
          (id) => !items.any((item) => item['id'] == id),
        );
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // Membuka detail produk
  Future<void> openProductDetail(Map<String, dynamic> item) async {
    try {
      final productId = int.parse(item['productId'].toString());

      final product = await CartApi.getProduct(productId);

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => DetailProduk(post: product),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      showMessage('Gagal membuka detail produk: $e');
    }
  }

  String getFarmerName(Map<String, dynamic> item) {
    return item['farmerName']?.toString() ?? 'Petani TaniMart';
  }

  // Format Rupiah
  String formatRupiah(dynamic price) {
    final value = double.tryParse(price.toString()) ?? 0;

    return 'Rp ${value.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.')}';
  }

  // Total harga produk yang dipilih
  double get totalPrice {
    double total = 0;

    for (final item in items) {
      if (selectedItems.contains(item['id'])) {
        final price = double.tryParse(item['price'].toString()) ?? 0;
        final quantity = int.tryParse(item['quantity'].toString()) ?? 0;

        total += price * quantity;
      }
    }

    return total;
  }

  // Pilih semua
  void selectAll(bool value) {
    setState(() {
      if (value) {
        selectedItems.addAll(
          items.map((item) => (item['id'] as num).toInt()),
        );
      } else {
        selectedItems.clear();
      }
    });
  }

  // Pilih satu produk
  void toggleSelected(int id, bool value) {
    setState(() {
      if (value) {
        selectedItems.add(id);
      } else {
        selectedItems.remove(id);
      }
    });
  }

  // Tambah quantity
  Future<void> increaseQuantity(Map<String, dynamic> item) async {
    final id = (item['id'] as num).toInt();
    final quantity = (item['quantity'] as num).toInt();
    final stock = (item['stock'] as num).toInt();

    if (quantity >= stock) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stok produk tidak mencukupi'),
        ),
      );
      return;
    }

    await changeQuantity(id, quantity + 1);
  }

  // Kurangi quantity
  Future<void> decreaseQuantity(Map<String, dynamic> item) async {
    final id = (item['id'] as num).toInt();
    final quantity = (item['quantity'] as num).toInt();

    if (quantity <= 1) {
      await deleteItem(id);
    } else {
      await changeQuantity(id, quantity - 1);
    }
  }

  // Update quantity ke backend
  Future<void> changeQuantity(int id, int quantity) async {
    final index = items.indexWhere((item) => item['id'] == id);
    if (index == -1) return;

    final oldQuantity = items[index]['quantity'];

    setState(() {
      items[index]['quantity'] = quantity;
    });

    try {
      await CartApi.updateQuantity(id, quantity);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        items[index]['quantity'] = oldQuantity;
      });

      showMessage('Gagal mengubah jumlah produk');
    }
  }

  // Hapus produk
  Future<void> deleteItem(int id) async {
    try {
      setState(() => isProcessing = true);

      await CartApi.remove(id);

      if (!mounted) return;

      setState(() {
        selectedItems.remove(id);
        items.removeWhere((item) => item['id'] == id);
      });
    } catch (e) {
      showMessage(e.toString());
    } finally {
      if (mounted) setState(() => isProcessing = false);
    }
  }


  Future<void> checkoutSelected() async {
    if (selectedItems.isEmpty) {
      showMessage('Pilih produk yang ingin di-checkout');
      return;
    }

    final address = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return const AddressDialog();
      },
    );

    if (!mounted) return;

    if (address == null || address.trim().isEmpty) return;

    try {
      setState(() => isProcessing = true);

      final cartItemIds = selectedItems.toList();

      final result = await CartApi.checkoutCart(
        cartItemIds: cartItemIds,
        deliveryAddress: address,
      );

      if (!mounted) return;

      final paymentData = result['payment'];

      if (paymentData is! Map) {
        throw Exception('Data pembayaran tidak ditemukan');
      }

      final payment = Map<String, dynamic>.from(paymentData);
      final orderData = Map<String, dynamic>.from(result['order']);
      final orderCode = orderData['orderCode'].toString();
      final redirectUrl = payment['redirectUrl']?.toString();

      if (redirectUrl == null || redirectUrl.isEmpty) {
        throw Exception('URL pembayaran tidak ditemukan');
      }

      setState(() {
        items.removeWhere(
          (item) => cartItemIds.contains(
            (item['id'] as num).toInt(),
          ),
        );

        selectedItems.clear();
      });

      final uri = Uri.parse(redirectUrl);

      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && mounted) {
        showMessage(
          'Pesanan berhasil dibuat, tetapi halaman pembayaran gagal dibuka.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      showMessage(
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() => isProcessing = false);
      }
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F4),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF174D2A),
        elevation: 0,
        title: const Text(
          'Keranjang Saya',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF174D2A),
              ),
            )
          : errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 50),
                      const SizedBox(height: 10),
                      Text(errorMessage!),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: fetchCart,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                )
              : items.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.shopping_cart_outlined,
                            size: 75,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 15),
                          const Text(
                            'Keranjang masih kosong',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF174D2A),
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Yuk, cari produk pertanian favoritmu!',
                          ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: fetchCart,
                            color: const Color(0xFF174D2A),
                            child: ListView(
                              padding: const EdgeInsets.all(16),
                              children: [
                                Row(
                                  children: [
                                    Checkbox(
                                      activeColor: const Color(0xFF174D2A),
                                      value: items.isNotEmpty &&
                                          selectedItems.length == items.length,
                                      onChanged: (value) {
                                        selectAll(value ?? false);
                                      },
                                    ),
                                    const Text(
                                      'Pilih Semua Produk',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),

                                ...items.map((item) {
                                  final id = (item['id'] as num).toInt();
                                  final quantity =
                                      (item['quantity'] as num).toInt();
                                  final stock =
                                      (item['stock'] as num).toInt();

                                  final imageUrl = item['imageUrl'];

                                  return InkWell(
                                    borderRadius: BorderRadius.circular(16),

                                    // KLIK KARTU UNTUK MEMBUKA DETAIL
                                    onTap: () => openProductDetail(item),

                                    child: Container(
                                      margin: const EdgeInsets.only(
                                        bottom: 18,
                                      ),
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: const Color(0xFFD5E2D0),
                                          width: 1.2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.04),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          // INFORMASI PETANI
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.storefront_rounded,
                                                color: Color(0xFF4B8A2E),
                                                size: 19,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  getFarmerName(item),
                                                  style: const TextStyle(
                                                    color: Color(0xFF174D2A),
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),

                                          const Padding(
                                            padding: EdgeInsets.symmetric(
                                              vertical: 12,
                                            ),
                                            child: Divider(
                                              height: 1,
                                              color: Color(0xFFE8EEE5),
                                            ),
                                          ),

                                          // INFORMASI PRODUK
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Checkbox(
                                                activeColor:
                                                    const Color(0xFF174D2A),
                                                value:
                                                    selectedItems.contains(id),
                                                onChanged: (value) {
                                                  toggleSelected(
                                                    id,
                                                    value ?? false,
                                                  );
                                                },
                                              ),

                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                child: imageUrl != null &&
                                                        imageUrl
                                                            .toString()
                                                            .isNotEmpty
                                                    ? Image.network(
                                                        imageUrl.toString(),
                                                        width: 75,
                                                        height: 75,
                                                        fit: BoxFit.cover,
                                                        errorBuilder:
                                                            (_, __, ___) {
                                                          return imagePlaceholder();
                                                        },
                                                      )
                                                    : imagePlaceholder(),
                                              ),

                                              const SizedBox(width: 12),

                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    // NAMA PRODUK DAN STOK
                                                    Row(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Expanded(
                                                          child: Text(
                                                            item['title']
                                                                    ?.toString() ??
                                                                'Produk',
                                                            maxLines: 2,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style:
                                                                const TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              fontSize: 14,
                                                              color: Color(
                                                                0xFF174D2A,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(width: 6),
                                                        Text(
                                                          'Stok: $stock ${item['unit'] ?? ''}',
                                                          style: TextStyle(
                                                            fontSize: 10,
                                                            color: Colors
                                                                .grey.shade600,
                                                          ),
                                                        ),
                                                      ],
                                                    ),

                                                    const SizedBox(height: 5),

                                                    // HARGA
                                                    Text(
                                                      formatRupiah(
                                                        item['price'],
                                                      ),
                                                      style: const TextStyle(
                                                        color:
                                                            Color(0xFF4B8A2E),
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),

                                                    const SizedBox(height: 9),

                                                    // QUANTITY DAN HAPUS
                                                    Row(
                                                      children: [
                                                        quantityButton(
                                                          Icons.remove,
                                                          () => decreaseQuantity(
                                                            item,
                                                          ),
                                                        ),
                                                        Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                            horizontal: 12,
                                                          ),
                                                          child: Text(
                                                            '$quantity',
                                                            style:
                                                                const TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                          ),
                                                        ),
                                                        quantityButton(
                                                          Icons.add,
                                                          () => increaseQuantity(
                                                            item,
                                                          ),
                                                        ),
                                                        const Spacer(),
                                                        InkWell(
                                                          onTap: () =>
                                                              deleteItem(id),
                                                          child: const Icon(
                                                            Icons
                                                                .delete_outline,
                                                            color: Colors.red,
                                                            size: 21,
                                                          ),
                                                        ),
                                                      ],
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
                                }),
                              ],
                            ),
                          ),
                        ),

                        // RINGKASAN PEMBAYARAN
                        Container(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            border: Border(
                              top: BorderSide(color: Color(0xFFEEEEEE)),
                            ),
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(22),
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Total Harga',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    formatRupiah(totalPrice),
                                    style: const TextStyle(
                                      color: Color(0xFF174D2A),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 15),
                              SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: ElevatedButton(
                                  onPressed: selectedItems.isEmpty || isProcessing
                                      ? null
                                      : checkoutSelected,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        const Color(0xFF174D2A),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: isProcessing
                                    ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text(
                                    'Checkout',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  )
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
      bottomNavigationBar: buildBottomNavigation(),
    );
  }

  Widget imagePlaceholder() {
    return Container(
      width: 75,
      height: 75,
      color: const Color(0xFFF5F5F5),
      child: const Icon(
        Icons.eco_outlined,
        color: Color(0xFF4B8A2E),
        size: 35,
      ),
    );
  }

  Widget quantityButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 25,
        height: 25,
        decoration: BoxDecoration(
          color: const Color(0xFFE8F0E3),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(
          icon,
          size: 16,
          color: const Color(0xFF174D2A),
        ),
      ),
    );
  }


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
                builder: (context) => const Explore_Users() ,
              ),
            );
            break;

          case 2:
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const Cart_Users() ,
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
