import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Detail_Pesanan extends StatefulWidget {
  final Map<String, dynamic> order;

  const Detail_Pesanan({super.key, required this.order});

  @override
  State<Detail_Pesanan> createState() => _Detail_PesananState();
}

class _Detail_PesananState extends State<Detail_Pesanan> {
  static const Color primaryGreen = Color(0xFF174D2A);
  static const Color lightGreen = Color(0xFF59834A);
  static const Color background = Colors.white;

  static const Color borderColor = Color(0xFFB8CBB5);
  static const Color textDark = Color(0xFF26352A);
  static const Color textSecondary = Color(0xFF59665C);

  static const String baseUrl = 'https://tanimart-be.vercel.app/api/v1';

  late Map<String, dynamic> order;
  bool isLoading = true;
  bool isUpdating = false;

  @override
  void initState() {
    super.initState();
    order = Map<String, dynamic>.from(widget.order);
    fetchDetail();
  }

  String formatRupiah(dynamic value) {
    final amount = double.tryParse(value.toString()) ?? 0;
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  String formatDate(dynamic value) {
    if (value == null) return '-';

    try {
      final date = DateTime.parse(value.toString()).toLocal();
      return DateFormat('dd MMMM yyyy, HH:mm', 'id_ID').format(date);
    } catch (_) {
      return value.toString();
    }
  }

  String formatStatus(String? status) {
    switch (status) {
      case 'pending':
        return 'Menunggu Pembayaran';
      case 'confirmed':
        return 'Dikonfirmasi';
      case 'processing':
        return 'Sedang Diproses';
      case 'ready_for_pickup':
        return 'Kurir sedang mengambil pesanan';
      case 'shipped':
        return 'Dalam Pengiriman';
      case 'completed':
        return 'Selesai';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return status ?? '-';
    }
  }

  Color statusColor(String? status) {
    switch (status) {
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      case 'pending':
        return Colors.orange;
      case 'shipped':
        return Colors.blue;
      default:
        return lightGreen;
    }
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<void> fetchDetail() async {
    final orderId = order['id'];

    if (orderId == null) {
      setState(() => isLoading = false);
      return;
    }

    try {
      final token = await getToken();

      final response = await http.get(
        Uri.parse('$baseUrl/orders/farmer/$orderId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final result = jsonDecode(response.body);

      if (response.statusCode == 200 && result['success'] == true) {
        if (!mounted) return;

        setState(() {
          order = Map<String, dynamic>.from(result['data']);
          isLoading = false;
        });
      } else {
        throw Exception(result['message'] ?? 'Gagal mengambil detail pesanan');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mengambil detail: $e')));
    }
  }

  List<String> availableStatuses(String? currentStatus) {
    switch (currentStatus) {
      case 'confirmed':
        return ['processing'];
      case 'processing':
        return ['ready_for_pickup'];
      case 'ready_for_pickup':
        return ['shipped'];
      default:
        return [];
    }
  }

  Future<void> updateStatus(String newStatus) async {
    setState(() => isUpdating = true);

    try {
      final token = await getToken();
      final orderId = order['id'];

      final response = await http.patch(
        Uri.parse('$baseUrl/orders/farmer/$orderId/status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'status': newStatus}),
      );

      final result = jsonDecode(response.body);

      if (response.statusCode == 200 && result['success'] == true) {
        await fetchDetail();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Status berhasil diperbarui'),
            backgroundColor: primaryGreen,
          ),
        );
      } else {
        throw Exception(result['message'] ?? 'Gagal memperbarui status');
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) {
        setState(() => isUpdating = false);
      }
    }
  }

  Future<void> showUpdateStatusDialog() async {
    final items = order['items'] is List ? order['items'] as List : [];
    if (items.isEmpty) return;

    final currentStatus = items.first['status']?.toString();
    final options = availableStatuses(currentStatus);

    if (options.isEmpty) return;

    String selectedStatus = options.first;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              scrollable: true,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 24,
              ),
              title: const Text(
                'Perbarui Status Pesanan',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: primaryGreen,
                ),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: DropdownButtonFormField<String>(
                  value: selectedStatus,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Status berikutnya',
                    labelStyle: const TextStyle(
                      fontSize: 13,
                      color: primaryGreen,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  items: options.map((status) {
                    return DropdownMenuItem<String>(
                      value: status,
                      child: Text(
                        formatStatus(status),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => selectedStatus = value);
                    }
                  },
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryGreen,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(90, 42),
                  ),
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text(
                    'Simpan',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true) {
      await updateStatus(selectedStatus);
    }
  }

  Widget infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ),
          const Text(':  '),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: primaryGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: lightGreen, size: 22),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: primaryGreen,
          ),
        ),
      ],
    );
  }

  Widget statusBadge(String? status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: statusColor(status).withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        formatStatus(status),
        style: TextStyle(
          color: statusColor(status),
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget imagePlaceholder() {
    return Container(
      width: 70,
      height: 70,
      color: const Color(0xFFF0F5ED),
      child: const Icon(Icons.eco, color: lightGreen, size: 30),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = order['items'] is List ? order['items'] as List : [];
    final payment = order['payment'] is Map
        ? Map<String, dynamic>.from(order['payment'])
        : <String, dynamic>{};

    final firstItemStatus = items.isNotEmpty
        ? items.first['status']?.toString()
        : null;

    final options = availableStatuses(firstItemStatus);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Detail Pesanan',
          style: TextStyle(
            color: primaryGreen,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: primaryGreen),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: primaryGreen))
          : RefreshIndicator(
              color: primaryGreen,
              onRefresh: fetchDetail,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor, width: 1.2),
                      ),

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          sectionTitle('Informasi Pesanan', Icons.receipt_long),
                          const SizedBox(height: 18),
                          infoRow(
                            'Kode Pesanan',
                            order['orderCode']?.toString() ?? '-',
                          ),
                          infoRow(
                            'Nama Pembeli',
                            order['username']?.toString() ?? '-',
                          ),
                          infoRow(
                            'Tanggal Pesanan',
                            formatDate(order['orderDate']),
                          ),
                          infoRow(
                            'Alamat',
                            order['deliveryAddress']?.toString() ?? '-',
                          ),
                          const Divider(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Status Transaksi',
                                style: TextStyle(
                                  color: Colors.black54,
                                  fontSize: 12,
                                ),
                              ),
                              statusBadge(order['status']?.toString()),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Informasi pembayaran
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor, width: 1.2),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          sectionTitle(
                            'Informasi Pembayaran',
                            Icons.account_balance_wallet,
                          ),
                          const SizedBox(height: 18),
                          infoRow(
                            'Metode',
                            payment['paymentMethod']?.toString() ?? '-',
                          ),
                          infoRow(
                            'Jenis Pembayaran',
                            payment['paymentType']?.toString() ?? '-',
                          ),
                          infoRow(
                            'ID Transaksi',
                            payment['transactionId']?.toString() ?? '-',
                          ),
                          infoRow(
                            'Tanggal Bayar',
                            formatDate(payment['paymentDate']),
                          ),
                          const Divider(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Status Pembayaran',
                                style: TextStyle(
                                  color: Colors.black54,
                                  fontSize: 12,
                                ),
                              ),
                              statusBadge(payment['status']?.toString()),
                            ],
                          ),
                          const SizedBox(height: 12),
                          infoRow(
                            'Total Dibayar',
                            formatRupiah(payment['amount'] ?? 0),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Daftar produk
                    Row(
                      children: [
                        const Text(
                          'Produk dalam Pesanan',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: primaryGreen,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${items.length} produk',
                          style: const TextStyle(
                            color: textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (items.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('Belum ada detail produk'),
                        ),
                      )
                    else
                      ...items.map((item) {
                        final imageUrl = item['imageUrl']?.toString();
                        final itemStatus = item['status']?.toString();

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: borderColor, width: 1.2),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child:
                                        imageUrl != null && imageUrl.isNotEmpty
                                        ? Image.network(
                                            imageUrl,
                                            width: 70,
                                            height: 70,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                imagePlaceholder(),
                                          )
                                        : imagePlaceholder(),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item['productName']?.toString() ??
                                              '-',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: primaryGreen,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          '${item['quantity'] ?? 0} × ${formatRupiah(item['price'] ?? 0)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          formatRupiah(item['subtotal'] ?? 0),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: lightGreen,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 22),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Status Produk',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.black54,
                                    ),
                                  ),
                                  statusBadge(itemStatus),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),

                    const SizedBox(height: 20),

                    // Tombol update status
                    if (options.isNotEmpty)
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: isUpdating ? null : showUpdateStatusDialog,
                          icon: isUpdating
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.edit_note),
                          label: Text(
                            isUpdating
                                ? 'Memperbarui...'
                                : 'Perbarui Status Pesanan',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryGreen,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),

                    const SizedBox(height: 25),
                  ],
                ),
              ),
            ),
    );
  }
}
