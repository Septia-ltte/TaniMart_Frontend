
import 'package:flutter/material.dart';

import 'package:tanimart_sas/models/posts.model.dart';
import 'package:tanimart_sas/models/categories.model.dart';
import 'package:tanimart_sas/services/api.services.dart';

import 'package:tanimart_sas/pages/users/beranda.dart';
import 'package:tanimart_sas/pages/users/cart.dart';
import 'package:tanimart_sas/pages/users/orders.dart';
import 'package:tanimart_sas/pages/users/profile.dart';
import 'package:tanimart_sas/pages/users/detail.dart';

class Explore_Users extends StatefulWidget {
  const Explore_Users({super.key});

  @override
  State<Explore_Users> createState() => _Explore_UsersState();
}

class _Explore_UsersState extends State<Explore_Users> {
  int selectedIndex = 1;

  int? selectedCategory;
  String searchQuery = '';

  late Future<List<dynamic>> exploreFuture;

  final TextEditingController searchController =
      TextEditingController();

  static const Color primaryGreen = Color(0xFF174D2A);
  static const Color lightGreen = Color(0xFFA8D68B);
  static const Color backgroundColor = Color(0xFFF8FAF6);

  @override
  void initState() {
    super.initState();

    exploreFuture = loadExploreData();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // ==============================
  // LOAD DATA
  // ==============================

  Future<List<dynamic>> loadExploreData() async {
    final results = await Future.wait([
      ApiService.getPosts(),
      ApiService.getCategories(),
    ]);

    final posts = results[0] as List<Post>;
    final categories = results[1] as List<Category>;

    final publishedPosts = posts
        .where((post) => post.status == 'published')
        .toList();

    return [publishedPosts, categories];
  }

  Future<void> refreshData() async {
    setState(() {
      exploreFuture = loadExploreData();
    });

    await exploreFuture;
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
          future: exploreFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState ==
                ConnectionState.waiting) {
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
                        style: const TextStyle(
                          color: Colors.grey,
                        ),
                      ),

                      const SizedBox(height: 20),

                      ElevatedButton(
                        onPressed: refreshData,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryGreen,
                        ),
                        child: const Text(
                          'Coba Lagi',
                          style: TextStyle(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            final posts = snapshot.data![0] as List<Post>;
            final categories =
                snapshot.data![1] as List<Category>;

            final filteredProducts = posts.where((post) {
              final matchesCategory =
                  selectedCategory == null ||
                  post.categoryId == selectedCategory;

              final matchesSearch =
                  searchQuery.isEmpty ||
                  post.title.toLowerCase().contains(
                    searchQuery.toLowerCase(),
                  ) ||
                  (post.description ?? '')
                      .toLowerCase()
                      .contains(searchQuery.toLowerCase());

              return matchesCategory && matchesSearch;
            }).toList();

            return RefreshIndicator(
              color: primaryGreen,
              onRefresh: refreshData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    buildHeader(),

                    buildSearchBar(),

                    buildCategorySection(categories),

                    buildProductSection(
                      filteredProducts,
                      categories,
                    ),

                    const SizedBox(height: 120),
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
      padding: const EdgeInsets.fromLTRB(22, 25, 22, 25),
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
          const Text(
            'Explore',
            style: TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            'Jelajahi berbagai hasil panen segar langsung dari petani.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              height: 1.5,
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
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 5),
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
                : null,
            border: InputBorder.none,
            contentPadding:
                const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ),
    );
  }

  // ==============================
  // CATEGORY SECTION
  // ==============================

  Widget buildCategorySection(List<Category> categories) {
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Kategori Produk',
              style: TextStyle(
                color: primaryGreen,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(height: 13),

          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                buildCategoryChip(
                  title: 'Semua',
                  categoryId: null,
                ),

                ...categories.map((category) {
                  return buildCategoryChip(
                    title: category.name,
                    categoryId: category.id,
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildCategoryChip({
    required String title,
    required int? categoryId,
  }) {
    final isSelected = selectedCategory == categoryId;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedCategory = categoryId;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(right: 9),
        padding: const EdgeInsets.symmetric(
          horizontal: 17,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: isSelected ? primaryGreen : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? primaryGreen
                : const Color(0xFFE5EBDD),
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : primaryGreen,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  // ==============================
  // PRODUCT SECTION
  // ==============================

// ==============================
// PRODUCT SECTION
// ==============================

  Widget buildProductSection(
    List<Post> products,
    List<Category> categories,
  ) {
    String categoryName = 'Semua Produk';

    if (selectedCategory != null) {
      for (final category in categories) {
        if (category.id == selectedCategory) {
          categoryName = category.name;
          break;
        }
      }
    }

    return Padding(
      padding: const EdgeInsets.only(top: 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    categoryName,
                    style: const TextStyle(
                      color: primaryGreen,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                Text(
                  '${products.length} produk',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 15),

          if (products.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 25,
              ),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 45,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Belum ada produk tersedia.',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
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
                  childAspectRatio: 0.56,
                ),
                itemBuilder: (context, index) {
                  return buildProductCard(products[index]);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget buildProductCard(Post post) {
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
