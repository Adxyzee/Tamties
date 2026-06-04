import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

class MarketplaceProduct {
  final String id;
  final String name;
  final String description;
  final double price;
  final String imageUrl;   // URL dari Cloudinary
  final String productLink; // Link toko (Tokopedia, Shopee, dsb)
  final String category;
  final String uploadedBy;  // uid admin
  final DateTime createdAt;

  MarketplaceProduct({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.productLink,
    required this.category,
    required this.uploadedBy,
    required this.createdAt,
  });

  factory MarketplaceProduct.fromMap(Map<String, dynamic> map) {
    return MarketplaceProduct(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      imageUrl: map['imageUrl'] ?? '',
      productLink: map['productLink'] ?? '',
      category: map['category'] ?? 'Umum',
      uploadedBy: map['uploadedBy'] ?? '',
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'description': description,
        'price': price,
        'imageUrl': imageUrl,
        'productLink': productLink,
        'category': category,
        'uploadedBy': uploadedBy,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}

class MarketplaceService {
  static final MarketplaceService _instance = MarketplaceService._internal();
  factory MarketplaceService() => _instance;
  MarketplaceService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();
  static const String _col = 'marketplace_products';

  // ── Stream semua produk, diurutkan terbaru ──────────────────
  Stream<List<MarketplaceProduct>> getProducts() {
    return _db
        .collection(_col)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => MarketplaceProduct.fromMap(d.data())).toList());
  }

  // ── Stream produk per kategori ──────────────────────────────
  Stream<List<MarketplaceProduct>> getProductsByCategory(String category) {
    return _db
        .collection(_col)
        .where('category', isEqualTo: category)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => MarketplaceProduct.fromMap(d.data())).toList());
  }

  // ── Tambah produk baru ──────────────────────────────────────
  Future<bool> addProduct({
    required String name,
    required String description,
    required double price,
    required String imageUrl,
    required String productLink,
    required String category,
    required String uploadedBy,
  }) async {
    try {
      final id = _uuid.v4();
      final product = MarketplaceProduct(
        id: id,
        name: name,
        description: description,
        price: price,
        imageUrl: imageUrl,
        productLink: productLink,
        category: category,
        uploadedBy: uploadedBy,
        createdAt: DateTime.now(),
      );
      await _db.collection(_col).doc(id).set(product.toMap());
      return true;
    } catch (e) {
      return false;
    }
  }

  // ── Edit produk ─────────────────────────────────────────────
  Future<bool> updateProduct(MarketplaceProduct product) async {
    try {
      await _db.collection(_col).doc(product.id).update(product.toMap());
      return true;
    } catch (e) {
      return false;
    }
  }

  // ── Hapus produk ────────────────────────────────────────────
  Future<bool> deleteProduct(String productId) async {
    try {
      await _db.collection(_col).doc(productId).delete();
      return true;
    } catch (e) {
      return false;
    }
  }
}
