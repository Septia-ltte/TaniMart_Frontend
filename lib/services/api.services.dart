import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/posts.model.dart';
import '../models/categories.model.dart';

class ApiService {
  static const String baseUrl = 'https://tanimart-be.vercel.app/api/v1';

  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<int?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('role');
  }

  static Future<void> removeToken() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('token');
    await prefs.remove('userId');
    await prefs.remove('username');
    await prefs.remove('email');
    await prefs.remove('role');
  }

  static Future<Map<String, String>> getAuthHeaders() async {
    final token = await getToken();

    if (token == null) {
      throw Exception('Token tidak ditemukan. Silakan login terlebih dahulu.');
    }

    return {'Authorization': 'Bearer $token'};
  }

  // ==============================
  // RESPONSE HANDLER
  // ==============================

  static Map<String, dynamic> handleResponse(http.Response response) {
    final result = jsonDecode(utf8.decode(response.bodyBytes));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return result;
    }

    throw Exception(result['message'] ?? 'Terjadi kesalahan pada server');
  }

  static Future<Map<String, dynamic>> handleMultipartResponse(
    http.StreamedResponse response,
  ) async {
    final result = await http.Response.fromStream(response);
    return handleResponse(result);
  }

  // ==============================
  // AUTH
  // ==============================

  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    final result = handleResponse(response);

    final data = result['data'];
    final user = data['user'];

    await saveToken(data['token']);

    final prefs = await SharedPreferences.getInstance();

    await prefs.setInt('userId', user['id']);
    await prefs.setString('username', user['username']);
    await prefs.setString('email', user['email']);
    await prefs.setInt('role', user['role']);

    return result;
  }

  static Future<Map<String, dynamic>> register(
    String username,
    String email,
    String password,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'email': email,
        'password': password,
      }),
    );

    return handleResponse(response);
  }

  // ==============================
  // ADMIN: CREATE FARMER
  // ==============================

  static Future<Map<String, dynamic>> createFarmer({
    required String username,
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/farmer'),
      headers: {'Content-Type': 'application/json', ...await getAuthHeaders()},
      body: jsonEncode({
        'username': username,
        'email': email,
        'password': password,
      }),
    );

    return handleResponse(response);
  }

  // ==============================
  // ADMIN: CREATE CUSTOMER
  // ==============================

  static Future<Map<String, dynamic>> createUser({
    required String username,
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/users'),
      headers: {'Content-Type': 'application/json', ...await getAuthHeaders()},
      body: jsonEncode({
        'username': username,
        'email': email,
        'password': password,
      }),
    );

    return handleResponse(response);
  }

  // ==============================
  // CATEGORIES
  // ==============================

  static Future<List<Category>> getCategories() async {
    final response = await http.get(Uri.parse('$baseUrl/categories'));

    final result = handleResponse(response);
    final List data = result['data']['categories'];

    return data.map((json) => Category.fromJson(json)).toList();
  }

  // ==============================
  // GET ALL PRODUCTS
  // ==============================

  static Future<List<Post>> getPosts() async {
    final response = await http.get(Uri.parse('$baseUrl/posts'));

    final result = handleResponse(response);
    final List data = result['data']['products'];

    return data.map((json) => Post.fromJson(json)).toList();
  }

  // ==============================
  // GET PRODUCT BY ID
  // ==============================

  static Future<Post> getPostById(int id) async {
    final response = await http.get(Uri.parse('$baseUrl/posts/$id'));

    final result = handleResponse(response);

    return Post.fromJson(result['data']['product']);
  }

  // ==============================
  // ADD PRODUCT
  // ==============================

  static Future<Map<String, dynamic>> addPost({
    required int categoryId,
    required String title,
    required String description,
    required String type,
    required num price,
    required int stock,
    required String unit,
    DateTime? harvestDate,
    DateTime? preOrder,
    File? image,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/posts'));

    request.headers.addAll(await getAuthHeaders());

    request.fields.addAll({
      'categoryId': categoryId.toString(),
      'title': title,
      'description': description,
      'type': type,
      'price': price.toString(),
      'stock': stock.toString(),
      'unit': unit,
    });

    if (harvestDate != null) {
      request.fields['harvestDate'] = harvestDate
          .toIso8601String()
          .split('T')
          .first;
    }

    if (preOrder != null) {
      request.fields['preOrder'] = preOrder.toIso8601String().split('T').first;
    }

    if (image != null) {
      request.files.add(await http.MultipartFile.fromPath('image', image.path));
    }

    final response = await request.send();

    return handleMultipartResponse(response);
  }

  // ==============================
  // UPDATE PRODUCT
  // ==============================

  static Future<Map<String, dynamic>> updatePost({
    required int id,
    int? categoryId,
    String? title,
    String? description,
    String? type,
    num? price,
    int? stock,
    String? unit,
    DateTime? harvestDate,
    DateTime? preOrder,
    String? status,
    File? image,
  }) async {
    final request = http.MultipartRequest(
      'PATCH',
      Uri.parse('$baseUrl/posts/$id'),
    );

    request.headers.addAll(await getAuthHeaders());

    if (categoryId != null) {
      request.fields['categoryId'] = categoryId.toString();
    }

    if (title != null) request.fields['title'] = title;
    if (description != null) request.fields['description'] = description;
    if (type != null) request.fields['type'] = type;
    if (price != null) request.fields['price'] = price.toString();
    if (stock != null) request.fields['stock'] = stock.toString();
    if (unit != null) request.fields['unit'] = unit;
    if (status != null) request.fields['status'] = status;

    if (harvestDate != null) {
      request.fields['harvestDate'] = harvestDate
          .toIso8601String()
          .split('T')
          .first;
    }

    if (preOrder != null) {
      request.fields['preOrder'] = preOrder.toIso8601String().split('T').first;
    }

    if (image != null) {
      request.files.add(await http.MultipartFile.fromPath('image', image.path));
    }

    final response = await request.send();

    return handleMultipartResponse(response);
  }

  // ==============================
  // DELETE PRODUCT
  // ==============================

  static Future<Map<String, dynamic>> deletePost(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/posts/$id'),
      headers: await getAuthHeaders(),
    );

    return handleResponse(response);
  }

  // ==============================
  // CART
  // ==============================

  // GET CART
  static Future<Map<String, dynamic>> getCart() async {
    final response = await http.get(
      Uri.parse('$baseUrl/cart'),
      headers: await getAuthHeaders(),
    );

    return handleResponse(response);
  }

  // ADD TO CART
  static Future<Map<String, dynamic>> addToCart({
    required int productId,
    int quantity = 1,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/cart'),
      headers: {'Content-Type': 'application/json', ...await getAuthHeaders()},
      body: jsonEncode({'productId': productId, 'quantity': quantity}),
    );

    return handleResponse(response);
  }

  // UPDATE CART QUANTITY
  static Future<Map<String, dynamic>> updateCart({
    required int id,
    required int quantity,
  }) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/cart/$id'),
      headers: {'Content-Type': 'application/json', ...await getAuthHeaders()},
      body: jsonEncode({'quantity': quantity}),
    );

    return handleResponse(response);
  }

  // DELETE CART ITEM
  static Future<Map<String, dynamic>> deleteCart(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/cart/$id'),
      headers: await getAuthHeaders(),
    );

    return handleResponse(response);
  }

  // ==============================
  // ORDERS
  // ==============================

  // CHECKOUT
  static Future<Map<String, dynamic>> checkout({
    required String deliveryAddress,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/orders/checkout'),
      headers: {'Content-Type': 'application/json', ...await getAuthHeaders()},
      body: jsonEncode({'deliveryAddress': deliveryAddress}),
    );

    return handleResponse(response);
  }

  // GET ALL ORDERS
  static Future<Map<String, dynamic>> getOrders() async {
    final response = await http.get(
      Uri.parse('$baseUrl/orders'),
      headers: await getAuthHeaders(),
    );

    return handleResponse(response);
  }

  // GET ORDER DETAIL
  static Future<Map<String, dynamic>> getOrderById(int id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/orders/$id'),
      headers: await getAuthHeaders(),
    );

    return handleResponse(response);
  }
}
