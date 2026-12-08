
class Post {
  final int id;
  final int farmerId;
  final int categoryId;
  final String title;
  final String? description;
  final String type;
  final num price;
  final int stock;
  final String? unit;
  final String? imageUrl;
  final String? imagePublicId;
  final DateTime? harvestDate;
  final DateTime? preOrder;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Post({
    required this.id,
    required this.farmerId,
    required this.categoryId,
    required this.title,
    required this.description,
    required this.type,
    required this.price,
    required this.stock,
    required this.unit,
    this.imageUrl,
    this.imagePublicId,
    this.harvestDate,
    this.preOrder,
    required this.status,
    this.createdAt,
    this.updatedAt,
  });

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      id: (json['id'] as num).toInt(),
      farmerId: (json['farmerId'] as num).toInt(),
      categoryId: (json['categoryId'] as num).toInt(),
      title: json['title'],
      description: json['description']?.toString(),
      type: json['type'],
      price: num.parse(json['price'].toString()),
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      unit: json['unit']?.toString(),
      imageUrl: json['imageUrl'],
      imagePublicId: json['imagePublicId'],
      harvestDate: json['harvestDate'] != null
          ? DateTime.parse(json['harvestDate'])
          : null,
      preOrder: json['preOrder'] != null
          ? DateTime.parse(json['preOrder'])
          : null,
      status: json['status'],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : null,
    );
  }
}
