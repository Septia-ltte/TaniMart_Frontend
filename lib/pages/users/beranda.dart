
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tanimart_sas/models/posts.model.dart';
import 'package:tanimart_sas/pages/users/explore.dart';
import 'package:tanimart_sas/services/api.services.dart';

import 'package:tanimart_sas/pages/users/cart.dart';
import 'package:tanimart_sas/pages/users/orders.dart';
import 'package:tanimart_sas/pages/users/profile.dart';
import 'package:tanimart_sas/pages/users/detail.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedIndex = 0;

  String username = 'Pengguna';
  String searchQuery = '';

  late Future<List<dynamic>> homeFuture;

  final TextEditingController searchController = TextEditingController();

  final PageController promoController = PageController();
  Timer? promoTimer;
  int currentPromo = 0;

  static const Color primaryGreen = Color(0xFF174D2A);
  static const Color lightGreen = Color(0xFFA8D68B);
  static const Color backgroundColor = Color(0xFFF8FAF6);

  final List<String> promoImages = [
    'assets/iklan 1.png',
    'assets/iklan 2.png',
    'assets/iklan 3.png',
  ];

  @override
  void initState() {
    super.initState();

    loadUsername();
    homeFuture = loadHomeData();
    startPromoTimer();
  }

  @override
  void dispose() {
    promoTimer?.cancel();
    promoController.dispose();
    searchController.dispose();
    super.dispose();
  }

  // ==============================
  // LOAD USERNAME
  // ==============================

  Future<void> loadUsername() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      username = prefs.getString('username') ?? 'Pengguna';
    });
  }

  // ==============================
  // LOAD DATA
  // ==============================

  Future<List<dynamic>> loadHomeData() async {
    final posts = await ApiService.getPosts();

    final publishedPosts = posts
        .where((post) => post.status == 'published')
        .toList();

    final recommendations = List<Post>.from(publishedPosts)
      ..shuffle(Random());

    return [publishedPosts, recommendations];
  }

  Future<void> refreshData() async {
    setState(() {
      homeFuture = loadHomeData();
    });

    await homeFuture;
  }

  // ==============================
  // FORMAT RUPIAH
  // ==============================

  String formatRupiah(num price) {
    return 'Rp ${price.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    )}';
  }

  // ==============================
  // FORMAT DATE
  // ==============================

  String formatDate(DateTime? date) {
    if (date == null) return '-';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  // ==============================
  // PRODUCT TYPE
  // ==============================

  String getTypeLabel(String type) {
    switch (type) {
      case 'regular':
        return 'Regular';
      case 'package':
        return 'Paket';
      case 'surprise_bag':
        return 'Harvest Bag';
      case 'pre_order':
        return 'Pre Order';
      default:
        return type;
    }
  }

  Color getTypeColor(String type) {
    switch (type) {
      case 'regular':
        return const Color(0xFF388E3C);
      case 'package':
        return const Color(0xFF1976D2);
      case 'surprise_bag':
        return const Color(0xFFEF8B25);
      case 'pre_order':
        return const Color(0xFF8E5BB7);
      default:
        return Colors.grey;
    }
  }

  // ==============================
  // BUILD
  // ==============================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<List<dynamic>>(
          future: homeFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: primaryGreen,
                ),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(25),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.wifi_off_rounded,
                        size: 55,
                        color: Colors.grey,
                      ),
                      const SizedBox(height: 15),
                      const Text(
                        'Gagal memuat data',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: refreshData,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryGreen,
                        ),
                        child: const Text(
                          'Coba Lagi',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            final publishedPosts =
                snapshot.data![0] as List<Post>;

            final recommendations =
                snapshot.data![1] as List<Post>;

            final searchResults = publishedPosts.where((post) {
              return searchQuery.isEmpty ||
                  post.title.toLowerCase().contains(
                    searchQuery.toLowerCase(),
                  );
            }).toList();

            final harvestBagPosts = publishedPosts
                .where((post) => post.type == 'surprise_bag')
                .toList();

            final preOrderPosts = publishedPosts
                .where((post) => post.type == 'pre_order')
                .toList();

            final harvestPosts = publishedPosts
                .where((post) =>
                    post.type == 'regular' ||
                    post.type == 'package')
                .toList();

            return RefreshIndicator(
              color: primaryGreen,
              onRefresh: refreshData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    buildHeader(),

                    if (searchQuery.isNotEmpty)
                      buildProductSection(
                        title: 'Hasil Pencarian',
                        subtitle:
                            '${searchResults.length} produk ditemukan',
                        products: searchResults,
                      ),

                    buildPromoCarousel(),

                    buildProductSection(
                      title: 'Rekomendasi Untukmu',
                      subtitle:
                          'Temukan berbagai produk pilihan dari petani',
                      products: recommendations,
                    ),

                    buildProductSection(
                      title: 'Paket Hemat',
                      subtitle:
                          'Pilihan Harvest Bag dengan harga menarik',
                      products: harvestBagPosts,
                    ),

                    buildProductSection(
                      title: 'Pre Order',
                      subtitle:
                          'Pesan hasil panen sebelum tersedia',
                      products: preOrderPosts,
                      showDate: true,
                    ),

                    buildProductSection(
                      title: 'Hasil Panen',
                      subtitle:
                          'Temukan berbagai hasil panen langsung dari petani',
                      products: harvestPosts,
                      showDate: true,
                    ),

                    const SizedBox(height: 110),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: buildBottomNavigation(),
    );
  }

  // ==============================
  // HEADER
  // ==============================

  Widget buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 25),
      decoration: const BoxDecoration(
        color: primaryGreen,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'TaniMart',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const Cart_Users(),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Text(
            'Halo, $username 👋',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 10),

          Text.rich(
            const TextSpan(
              children: [
                TextSpan(text: 'Panen segar,\n'),
                TextSpan(
                  text: 'langsung dari petani.',
                  style: TextStyle(
                    color: Color(0xFFFFD94A),
                  ),
                ),
              ],
            ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 27,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Temukan hasil panen berkualitas dengan harga bersahabat.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 24),

          // SEARCH BAR
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: TextField(
              controller: searchController,
              onChanged: (value) {
                setState(() {
                  searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Cari sayur, buah, beras...',
                hintStyle: const TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  color: primaryGreen,
                ),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          searchController.clear();
                          setState(() {
                            searchQuery = '';
                          });
                        },
                      )
                    : const Icon(
                        Icons.tune_rounded,
                        color: primaryGreen,
                      ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==============================
  // SEARCH
  // ==============================

  Widget buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: const Color(0xFFE5EBDD),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: TextField(
          controller: searchController,
          onChanged: (value) {
            setState(() {
              searchQuery = value;
            });
          },
          decoration: InputDecoration(
            hintText: 'Cari sayur, buah, beras...',
            hintStyle: const TextStyle(
              color: Colors.grey,
              fontSize: 13,
            ),
            prefixIcon: const Icon(
              Icons.search,
              color: primaryGreen,
            ),
            border: InputBorder.none,
            contentPadding:
                const EdgeInsets.symmetric(vertical: 16),
            suffixIcon: searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.grey,
                    ),
                    onPressed: () {
                      searchController.clear();

                      setState(() {
                        searchQuery = '';
                      });
                    },
                  )
                : const Icon(
                    Icons.tune_rounded,
                    color: primaryGreen,
                  ),
          ),
        ),
      ),
    );
  }

  // ==============================
  // PROMO CAROUSEL
  // ==============================

  void startPromoTimer() {
    promoTimer = Timer.periodic(
      const Duration(seconds: 4),
      (timer) {
        if (!mounted || !promoController.hasClients) return;

        currentPromo =
            (currentPromo + 1) % promoImages.length;

        promoController.animateToPage(
          currentPromo,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      },
    );
  }

  Widget buildPromoCarousel() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      child: Column(
        children: [
          SizedBox(
            height: 165,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(17),
              child: PageView.builder(
                controller: promoController,
                itemCount: promoImages.length,
                onPageChanged: (index) {
                  setState(() {
                    currentPromo = index;
                  });
                },
                itemBuilder: (context, index) {
                  return Image.asset(
                    promoImages[index],
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: const Color(0xFFE8F0E2),
                        child: const Center(
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            size: 40,
                            color: primaryGreen,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              promoImages.length,
              (index) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin:
                      const EdgeInsets.symmetric(horizontal: 3),
                  width: currentPromo == index ? 19 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: currentPromo == index
                        ? primaryGreen
                        : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ==============================
  // SECTION TITLE
  // ==============================

  Widget buildSectionTitle(
    String title,
    String subtitle,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: primaryGreen,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // ==============================
  // PRODUCT SECTION
  // ==============================

  Widget buildProductSection({
    required String title,
    required String subtitle,
    required List<Post> products,
    bool showDate = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildSectionTitle(title, subtitle),
          const SizedBox(height: 12),

          if (products.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 10,
              ),
              child: Text(
                'Belum ada produk tersedia.',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
              ),
              child: GridView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                primary: false,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: products.length,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 15,
                  childAspectRatio: 0.54,
                ),
                itemBuilder: (context, index) {
                  return buildProductCard(
                    products[index],
                    showDate: showDate,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  // ==============================
  // PRODUCT CARD
  // ==============================

  Widget buildProductCard(
    Post post, {
    bool showDate = false,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DetailProduk(post: post),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFEAEFE7),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 9,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(18),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: buildProductImage(post),
                    ),
                  ),

                  Positioned(
                    top: 10,
                    left: 10,
                    child: buildTypeLabel(post.type),
                  ),
                ],
              ),
            ),

            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF263328),
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      post.description?.isNotEmpty == true
                          ? post.description!
                          : 'Produk segar langsung dari petani.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),

                    if (showDate) ...[
                      const SizedBox(height: 5),
                      Text(
                        post.type == 'pre_order'
                            ? 'Pre Order: ${formatDate(post.preOrder)}'
                            : 'Panen: ${formatDate(post.harvestDate)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 10,
                        ),
                      ),
                    ],

                    const Spacer(),

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            formatRupiah(post.price),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: primaryGreen,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        const SizedBox(width: 5),

                        buildAddCartButton(post),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==============================
  // PRODUCT IMAGE
  // ==============================

  Widget buildProductImage(Post post) {
    if (post.imageUrl != null &&
        post.imageUrl!.isNotEmpty) {
      return Image.network(
        post.imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return buildProductPlaceholder();
        },
      );
    }

    return buildProductPlaceholder();
  }

  Widget buildProductPlaceholder() {
    return Container(
      color: const Color(0xFFE8F0E2),
      child: const Center(
        child: Icon(
          Icons.eco_rounded,
          size: 45,
          color: Color(0xFF7A9D68),
        ),
      ),
    );
  }

  // ==============================
  // PRODUCT TYPE LABEL
  // ==============================

  Widget buildTypeLabel(String type) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: getTypeColor(type).withOpacity(0.12),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        getTypeLabel(type),
        style: TextStyle(
          color: getTypeColor(type),
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ==============================
  // ADD TO CART
  // ==============================

  Widget buildAddCartButton(Post post) {
    return InkWell(
      onTap: () => addProductToCart(post),
      borderRadius: BorderRadius.circular(10),
      child: const Padding(
        padding: EdgeInsets.all(4),
        child: Icon(
          Icons.shopping_cart_outlined,
          color: primaryGreen,
          size: 21,
        ),
      ),
    );
  }

  Future<void> addProductToCart(Post post) async {
    if (post.stock <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maaf, stok produk sedang habis.'),
        ),
      );
      return;
    }

    try {
      await ApiService.addToCart(
        productId: post.id,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${post.title} berhasil ditambahkan ke keranjang',
          ),
          backgroundColor: primaryGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menambahkan produk: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ==============================
  // BOTTOM NAVIGATION
  // ==============================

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
