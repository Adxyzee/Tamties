import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

class AffiliateProduct {
  final String id;
  final String name;
  final String category;
  final double price;
  final String imageUrl;
  final String description;
  final String affiliateLink;
  final double commission;
  final int sold;
  final String communityId;

  AffiliateProduct({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.imageUrl,
    required this.description,
    required this.affiliateLink,
    required this.communityId,
    this.commission = 0.0,
    this.sold = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'price': price,
      'imageUrl': imageUrl,
      'description': description,
      'affiliateLink': affiliateLink,
      'commission': commission,
      'sold': sold,
      'communityId': communityId,
    };
  }

  factory AffiliateProduct.fromMap(Map<String, dynamic> map) {
    return AffiliateProduct(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      category: map['category'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      imageUrl: map['imageUrl'] ?? '',
      description: map['description'] ?? '',
      affiliateLink: map['affiliateLink'] ?? '',
      communityId: map['communityId'] ?? '',
      commission: (map['commission'] ?? 0).toDouble(),
      sold: map['sold'] ?? 0,
    );
  }
}

class AffiliateProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();

  List<AffiliateProduct> _products = [];
  bool _isLoading = false;
  String? _error;

  List<AffiliateProduct> get products => _products;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchProducts({String? communityId}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      Query query = _firestore.collection('affiliate_products');
      
      if (communityId != null) {
        query = query.where('communityId', isEqualTo: communityId);
      } else {
        query = query.orderBy('name');
      }

      final snapshot = await query.get();

      _products = snapshot.docs
          .map((doc) => AffiliateProduct.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addProduct({
    required String name,
    required String category,
    required double price,
    required String imageUrl,
    required String description,
    required String affiliateLink,
    required String communityId,
    double commission = 0.0,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final id = _uuid.v4();
      final product = AffiliateProduct(
        id: id,
        name: name,
        category: category,
        price: price,
        imageUrl: imageUrl,
        description: description,
        affiliateLink: affiliateLink,
        communityId: communityId,
        commission: commission,
      );

      await _firestore
          .collection('affiliate_products')
          .doc(id)
          .set(product.toMap());

      _products.add(product);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      debugPrint('addProduct error: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProduct(AffiliateProduct product) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _firestore
          .collection('affiliate_products')
          .doc(product.id)
          .set(product.toMap());

      final index = _products.indexWhere((p) => p.id == product.id);
      if (index >= 0) {
        _products[index] = product;
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> deleteProduct(String productId) async {
    try {
      await _firestore
          .collection('affiliate_products')
          .doc(productId)
          .delete();

      _products.removeWhere((p) => p.id == productId);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  List<AffiliateProduct> getProductsByCategory(String category) {
    return _products.where((p) => p.category == category).toList();
  }
}
