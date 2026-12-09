
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class DetailPesanan_Users extends StatefulWidget {
  final Map<String, dynamic> order;

  const DetailPesanan_Users({
    super.key,
    required this.order,
  });

  @override
  State<DetailPesanan_Users> createState() =>
      _DetailPesanan_UsersState();
}

class _DetailPesanan_UsersState
    extends State<DetailPesanan_Users> {
  static const String baseUrl =
      'https://tanimart-be.vercel.app/api/v1';

  static const Color primaryGreen = Color(0xFF174D2A);
  static const Color lightGreen = Color(0xFF59834A);
  static const Color borderGreen = Color(0xFFDCE7DA);
  static const Color backgroundColor = Color(0xFFF6F8F4);

  bool isLoading = false;

  Future<void> fetchLatestOrder() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('$baseUrl/orders/my'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final result = jsonDecode(response.body);

      if (response.statusCode == 200 &&
          result['success'] == true) {
        final List<dynamic> data = result['data'] ?? [];

        final latestOrder = data.firstWhere(
          (item) => item['id'].toString() == currentOrder['id'].toString(),
          orElse: () => null,
        );

        if (latestOrder != null && mounted) {
          debugPrint('STATUS PESANAN: ${latestOrder['status']}');
          debugPrint('STATUS SETIAP PRODUK: ${latestOrder['items']}');
          setState(() {
            currentOrder = Map<String, dynamic>.from(latestOrder);
          });
        }
      }
    } catch (e) {
      debugPrint('Gagal memperbarui detail pesanan: $e');
    }
  }

  late Map<String, dynamic> currentOrder;

  Map<String, dynamic> get order => currentOrder;

  @override
  void initState() {
    super.initState();
    currentOrder = Map<String, dynamic>.from(widget.order);
    fetchLatestOrder();
  }

  // =========================
  // DATA PESANAN
  // =========================

  List<dynamic> getItems() {
    final items = order['items'] ??
        order['orderItems'] ??
        order['order_items'];

    if (items is List) return items;
    return [];
  }

  String getOrderCode() {
    return (order['orderCode'] ??
            order['order_code'] ??
            order['id'] ??
            '-')
        .toString();
  }

  String getOrderStatus() {
    return (order['status'] ?? 'pending')
        .toString()
        .toLowerCase();
  }

  String getOrderDate() {
    final value = order['orderDate'] ??
        order['order_date'] ??
        order['createdAt'] ??
        order['created_at'];

    if (value == null) return '-';

    try {
      final date = DateTime.parse(value.toString()).toLocal();

      return '${date.day.toString().padLeft(2, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return value.toString();
    }
  }

  String getDeliveryAddress() {
    return (order['deliveryAddress'] ??
            order['delivery_address'] ??
            '-')
        .toString();
  }

  double getOrderTotal() {
    final value = order['totalPrice'] ??
        order['total_price'] ??
        0;

    return double.tryParse(value.toString()) ?? 0;
  }

  // =========================
  // INFORMASI PEMBAYARAN
  // =========================

  String getPaymentStatus() {
    return (order['paymentStatus'] ??
            order['payment_status'] ??
            '-')
        .toString()
        .toLowerCase();
  }

  String getPaymentMethod() {
    return (order['paymentMethod'] ??
            order['payment_method'] ??
            '-')
        .toString();
  }

  String getPaymentDate() {
    final value = order['paymentDate'] ??
        order['payment_date'];

    if (value == null) return '-';

    try {
      final date = DateTime.parse(value.toString()).toLocal();

      return '${date.day.toString().padLeft(2, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return value.toString();
    }
  }

  String formatPaymentMethod(String method) {
    switch (method.toLowerCase()) {
      case 'midtrans_snap':
        return 'Midtrans Snap';
      default:
        return method == '-' ? 'Belum tersedia' : method;
    }
  }

  String formatPaymentStatus(String status) {
    switch (status.toLowerCase()) {
      case 'success':
        return 'Berhasil';
      case 'pending':
        return 'Menunggu Pembayaran';
      case 'failed':
        return 'Gagal';
      case 'refunded':
        return 'Dana Dikembalikan';
      default:
        return status == '-' ? 'Belum tersedia' : status;
    }
  }

  Color getPaymentStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'success':
        return Colors.green;
      case 'failed':
        return Colors.red;
      case 'refunded':
        return Colors.blue;
      case 'pending':
      default:
        return Colors.orange;
    }
  }

  String formatRupiah(dynamic value) {
    final number =
        double.tryParse(value.toString()) ?? 0;

    final formatted = number.toInt().toString();
    final result = formatted.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );

    return 'Rp$result';
  }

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

  Future<void> continuePayment() async {
    final orderCode = getOrderCode();

    if (orderCode == '-' || orderCode.isEmpty) return;

    setState(() => isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.post(
        Uri.parse(
          '$baseUrl/payments/continue/${Uri.encodeComponent(orderCode)}',
        ),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final result = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200 &&
          result['success'] == true) {
        final data = result['data'];

        final redirectUrl = data is Map
            ? data['redirectUrl']?.toString()
            : result['redirectUrl']?.toString();

        if (redirectUrl == null || redirectUrl.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Link pembayaran tidak ditemukan.'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        final uri = Uri.tryParse(redirectUrl);

        if (uri == null ||
            !uri.hasScheme ||
            (uri.scheme != 'https' && uri.scheme != 'http')) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Link pembayaran tidak valid.'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        final opened = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );

        if (!opened && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Tidak dapat membuka halaman pembayaran.',
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message'] ??
                  'Gagal melanjutkan pembayaran.',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kesalahan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // BATALKAN PESANAN //
  Future<void> cancelOrder() async {
    final orderId = order['id'];

    if (orderId == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Batalkan Pesanan?',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: primaryGreen,
            ),
          ),
          content: const Text(
            'Apakah kamu yakin ingin membatalkan pesanan ini? '
            'Stok produk akan dikembalikan dan pesanan tidak bisa dibayar lagi.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text(
                'Tidak',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Ya, Batalkan'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    setState(() => isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.patch(
        Uri.parse('$baseUrl/orders/$orderId/cancel'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final result = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200 &&
          result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pesanan berhasil dibatalkan.'),
            backgroundColor: primaryGreen,
          ),
        );

        // Kembali ke halaman pesanan dan minta daftar diperbarui.
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message'] ?? 'Gagal membatalkan pesanan.',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kesalahan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // =========================
  // SELESAIKAN PESANAN
  // =========================

  Future<void> confirmOrderCompleted() async {
    final orderId = order['id'];

    if (orderId == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Selesaikan Pesanan?',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: primaryGreen,
            ),
          ),
          content: const Text(
            'Pastikan pesanan sudah kamu terima dengan baik. '
            'Setelah diselesaikan, status pesanan akan berubah menjadi selesai.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text(
                'Batal',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryGreen,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Ya, Selesaikan'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    setState(() => isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.patch(
        Uri.parse('$baseUrl/orders/$orderId/complete'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      final result = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200 &&
          result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pesanan berhasil diselesaikan!'),
            backgroundColor: primaryGreen,
          ),
        );

        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message'] ??
                  'Gagal menyelesaikan pesanan',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kesalahan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // =========================
  // WIDGET DETAIL
  // =========================

  Widget _detailContainer({
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderGreen),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(
    String title, {
    IconData? icon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: primaryGreen, size: 20),
            const SizedBox(width: 8),
          ],
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: primaryGreen,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
    String label,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: valueColor ?? Colors.black87,
                fontSize: 13,
                fontWeight:
                    isBold ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailProduct(
    Map<String, dynamic> item,
  ) {
    final productName = (item['productName'] ??
            item['product_name'] ??
            item['title'] ??
            'Produk')
        .toString();

    final imageUrl = (item['imageUrl'] ??
            item['image_url'] ??
            '')
        .toString();

    final quantity = item['quantity'] ?? 0;
    final price = item['price'] ?? 0;
    final subtotal = item['subtotal'] ??
        ((double.tryParse(price.toString()) ?? 0) *
            (double.tryParse(quantity.toString()) ?? 0));

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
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
                      return _productPlaceholder();
                    },
                  )
                : _productPlaceholder(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  productName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$quantity x ${formatRupiah(price)}',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  formatRupiah(subtotal),
                  style: const TextStyle(
                    color: primaryGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _productPlaceholder() {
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
  // BUILD
  // =========================

  @override
  Widget build(BuildContext context) {
    final status = getOrderStatus();
    final statusColor = getStatusColor(status);
    final items = getItems();
    final paymentStatus = getPaymentStatus();

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Detail Pesanan',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: RefreshIndicator(
        color: primaryGreen,
        onRefresh: fetchLatestOrder,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // STATUS PESANAN
              _detailContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.receipt_long,
                          color: primaryGreen,
                          size: 22,
                        ),
                        const SizedBox(width: 9),
                        const Expanded(
                          child: Text(
                            'Informasi Pesanan',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: primaryGreen,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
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
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _detailRow(
                      'Kode Pesanan',
                      getOrderCode(),
                    ),
                    _detailRow(
                      'Tanggal Pesanan',
                      getOrderDate(),
                    ),
                  ],
                ),
              ),
        
              const SizedBox(height: 16),
        
              // ALAMAT PENGIRIMAN
              _detailContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle(
                      'Alamat Pengiriman',
                      icon: Icons.location_on_outlined,
                    ),
                    Text(
                      getDeliveryAddress(),
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
        
              const SizedBox(height: 16),
        
              // PRODUK
              _detailContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle(
                      'Produk yang Dibeli',
                      icon: Icons.shopping_bag_outlined,
                    ),
                    if (items.isEmpty)
                      const Text(
                        'Tidak ada detail produk.',
                        style: TextStyle(color: Colors.grey),
                      )
                    else
                      ...items.map((item) {
                        return _buildDetailProduct(
                          Map<String, dynamic>.from(item),
                        );
                      }),
                  ],
                ),
              ),
        
              const SizedBox(height: 16),
        
              // INFORMASI PEMBAYARAN
              _detailContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle(
                      'Informasi Pembayaran',
                      icon: Icons.account_balance_wallet_outlined,
                    ),
                    _detailRow(
                      'Metode Pembayaran',
                      formatPaymentMethod(getPaymentMethod()),
                    ),
                    _detailRow(
                      'Status Pembayaran',
                      formatPaymentStatus(paymentStatus),
                      isBold: true,
                      valueColor:
                          getPaymentStatusColor(paymentStatus),
                    ),
                    _detailRow(
                      'Tanggal Pembayaran',
                      getPaymentDate() == '-'
                          ? 'Belum dibayar'
                          : getPaymentDate(),
                    ),
                  ],
                ),
              ),
        
              const SizedBox(height: 16),
        
              // TOTAL PEMBAYARAN
              _detailContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle(
                      'Rincian Pembayaran',
                      icon: Icons.receipt_outlined,
                    ),
                    _detailRow(
                      'Total Produk',
                      formatRupiah(getOrderTotal()),
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Pembayaran',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          formatRupiah(getOrderTotal()),
                          style: const TextStyle(
                            color: primaryGreen,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
        
              const SizedBox(height: 24),
        
              // TOMBOL LANJUTKAN PEMBAYARAN
              if (status == 'pending' &&
                  paymentStatus == 'pending')
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: isLoading
                        ? null
                        : continuePayment,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE99B27),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Row(
                            mainAxisAlignment:
                                MainAxisAlignment.center,
                            children: [
                              Icon(Icons.payment),
                              SizedBox(width: 8),
                              Text(
                                'Lanjutkan Pembayaran',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
        
              if (status == 'pending' &&
                  paymentStatus == 'pending')
                const SizedBox(height: 12),
        
              // TOMBOL BATALKAN PESANAN
              if (status == 'pending' &&
                  paymentStatus == 'pending')
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton(
                    onPressed: isLoading ? null : cancelOrder,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.cancel_outlined),
                        SizedBox(width: 8),
                        Text(
                          'Batalkan Pesanan',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        
              const SizedBox(height: 24),
        
              // TOMBOL SELESAIKAN PESANAN
              if (status == 'shipped')
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: isLoading
                        ? null
                        : confirmOrderCompleted,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Row(
                            mainAxisAlignment:
                                MainAxisAlignment.center,
                            children: [
                              Icon(Icons.check_circle_outline),
                              SizedBox(width: 8),
                              Text(
                                'Selesaikan Pesanan',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
        
              if (status == 'completed')
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.green.withOpacity(0.3),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: Colors.green,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Pesanan ini sudah selesai. Terima kasih telah berbelanja di TaniMart!',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}
