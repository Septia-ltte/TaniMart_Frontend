
import 'package:flutter/material.dart';
import 'package:tanimart_sas/models/posts.model.dart';
import 'package:tanimart_sas/pages/users/cart.dart';
import 'package:url_launcher/url_launcher.dart';

class DetailProduk extends StatelessWidget {
  final Post post;
  final String? categoryName;

  const DetailProduk({
    super.key,
    required this.post,
    this.categoryName,
  });

  static const Color primary = Color(0xFF174D2A);
  static const Color background = Colors.white;

  String formatRupiah(num price) {
    return 'Rp ${price.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    )}';
  }

  String formatType(String type) {
    switch (type) {
      case 'regular':
        return 'Produk Reguler';
      case 'package':
        return 'Paket Produk';
      case 'surprise_bag':
        return 'Surprise Bag';
      case 'pre_order':
        return 'Pre-Order';
      default:
        return type;
    }
  }

  // CHECKOUT LANGSUNG
  Future<void> checkoutDirect(BuildContext context) async {
    final address = await showDialog<String>(
      context: context,
      builder: (dialogContext) => const AddressDialog(),
    );

    if (!context.mounted) return;
    if (address == null || address.trim().isEmpty) return;

    try {
      final result = await CartApi.checkoutDirect(
        productId: post.id,
        quantity: 1,
        deliveryAddress: address,
      );

      if (!context.mounted) return;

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

      final uri = Uri.tryParse(redirectUrl);

      if (uri == null ||
          (uri.scheme != 'https' && uri.scheme != 'http')) {
        throw Exception('URL pembayaran tidak valid');
      }

      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && context.mounted) {
        throw Exception('Gagal membuka halaman pembayaran');
      }
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // TAMBAH KE KERANJANG
  Future<void> addToCart(BuildContext context) async {
    try {
      await CartApi.add(post.id);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produk ditambahkan ke keranjang.'),
          backgroundColor: primary,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: background,
            surfaceTintColor: background,
            pinned: true,
            elevation: 0,
            leading: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(
                Icons.arrow_back_ios_new,
                color: primary,
                size: 20,
              ),
            ),
            title: const Text(
              'Detail Produk',
              style: TextStyle(
                color: primary,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            centerTitle: true,
          ),

          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // FOTO PRODUK
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  height: 380,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: post.imageUrl != null &&
                          post.imageUrl!.isNotEmpty
                      ? Image.network(
                          post.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const Icon(
                            Icons.eco,
                            size: 70,
                            color: primary,
                          ),
                        )
                      : const Icon(
                          Icons.image_outlined,
                          size: 70,
                          color: Colors.grey,
                        ),
                ),

                const SizedBox(height: 22),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // TIPE PRODUK
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _tag(formatType(post.type)),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // NAMA PRODUK
                      Text(
                        post.title,
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                          color: primary,
                        ),
                      ),

                      const SizedBox(height: 9),

                      // HARGA
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatRupiah(post.price),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF4B8A2E),
                            ),
                          ),
                          if (post.unit != null &&
                              post.unit!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 5,
                                bottom: 4,
                              ),
                              child: Text(
                                '/ ${post.unit}',
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 22),

                      // STOK
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.inventory_2_outlined,
                              color: primary,
                              size: 23,
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Stok tersedia',
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                            Text(
                              '${post.stock} ${post.unit ?? 'unit'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 25),

                      // DESKRIPSI
                      const Text(
                        'Deskripsi Produk',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: primary,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        post.description?.isNotEmpty == true
                            ? post.description!
                            : 'Belum ada deskripsi produk.',
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.7,
                          color: Colors.black54,
                        ),
                      ),

                      const SizedBox(height: 25),

                      // TANGGAL PANEN
                      if (post.harvestDate != null) ...[
                        const Text(
                          'Informasi Panen',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: primary,
                          ),
                        ),

                        const SizedBox(height: 12),

                        _infoRow(
                          Icons.calendar_month_outlined,
                          'Tanggal Panen',
                          '${post.harvestDate!.day}/'
                              '${post.harvestDate!.month}/'
                              '${post.harvestDate!.year}',
                        ),

                        const SizedBox(height: 20),
                      ],

                      // BATAS PRE-ORDER
                      if (post.preOrder != null)
                        _infoRow(
                          Icons.event_available_outlined,
                          'Batas Pre-Order',
                          '${post.preOrder!.day}/'
                              '${post.preOrder!.month}/'
                              '${post.preOrder!.year}',
                        ),

                      const SizedBox(height: 35),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),

      // TOMBOL BAWAH
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 13, 20, 13),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 10,
                offset: Offset(0, -3),
              ),
            ],
          ),
          child: Row(
            children: [
              // KERANJANG
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: post.stock <= 0
                        ? null
                        : () => addToCart(context),
                    icon: const Icon(
                      Icons.shopping_cart_outlined,
                      size: 20,
                    ),
                    label: const Text('Keranjang'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: primary,
                      side: const BorderSide(color: primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              // CHECKOUT LANGSUNG
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: post.stock <= 0
                        ? null
                        : () => checkoutDirect(context),
                    icon: const Icon(
                      Icons.shopping_bag_outlined,
                      size: 20,
                    ),
                    label: const Text('Checkout'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // TAG PRODUK
  Widget _tag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFE3EEDC),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: primary,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  // INFORMASI PRODUK
  Widget _infoRow(
    IconData icon,
    String title,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: primary, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.black54,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: primary,
            ),
          ),
        ],
      ),
    );
  }
}

// DIALOG ALAMAT PENGIRIMAN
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
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF174D2A),
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            final address = addressController.text.trim();

            if (address.isEmpty) return;

            Navigator.pop(context, address);
          },
          child: const Text('Lanjutkan'),
        ),
      ],
    );
  }
}
