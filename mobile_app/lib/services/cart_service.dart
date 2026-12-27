import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/catalog_models.dart';

class CartItemModel {
  final int itemId;
  final String itemName;
  final String sellerId;
  final String sellerName;
  final num price;
  final int maxQuantity;
  final String? imageUrl;
  int quantity;

  CartItemModel({
    required this.itemId,
    required this.itemName,
    required this.sellerId,
    required this.sellerName,
    required this.price,
    required this.maxQuantity,
    this.imageUrl,
    required this.quantity,
  });

  Map<String, dynamic> toJson() => {
    'itemId': itemId,
    'itemName': itemName,
    'sellerId': sellerId,
    'sellerName': sellerName,
    'price': price,
    'maxQuantity': maxQuantity,
    'imageUrl': imageUrl,
    'quantity': quantity,
  };

  factory CartItemModel.fromJson(Map<String, dynamic> json) => CartItemModel(
    itemId: (json['itemId'] as num).toInt(),
    itemName: (json['itemName'] ?? '') as String,
    sellerId: (json['sellerId'] ?? '') as String,
    sellerName: (json['sellerName'] ?? '') as String,
    price: (json['price'] ?? 0) as num,
    maxQuantity: ((json['maxQuantity'] ?? 1) as num).toInt(),
    imageUrl: json['imageUrl'] as String?,
    quantity: ((json['quantity'] ?? 1) as num).toInt(),
  );
}

class CartService {
  static const _storageKey = 'sellmate_cart_v1';
  static final ValueNotifier<List<CartItemModel>> items =
      ValueNotifier<List<CartItemModel>>([]);

  static int get totalCount =>
      items.value.fold<int>(0, (sum, e) => sum + e.quantity);

  static num get totalPrice =>
      items.value.fold<num>(0, (sum, e) => sum + e.price * e.quantity);

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) {
      items.value = [];
      return;
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      items.value = list
          .map((e) => CartItemModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      items.value = [];
    }
  }

  static Future<void> _persist(List<CartItemModel> next) async {
    items.value = List<CartItemModel>.unmodifiable(next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(next.map((e) => e.toJson()).toList()),
    );
  }

  static Future<void> addItem(ItemModel item, {int quantity = 1}) async {
    final next = List<CartItemModel>.from(items.value);
    final idx = next.indexWhere((e) => e.itemId == item.id);
    if (idx >= 0) {
      final current = next[idx];
      final newQty = (current.quantity + quantity).clamp(1, item.quantity);
      next[idx] = CartItemModel(
        itemId: item.id,
        itemName: item.name,
        sellerId: item.sellerId,
        sellerName: item.sellerName,
        price: item.price,
        maxQuantity: item.quantity,
        imageUrl: item.imageUrl,
        quantity: newQty,
      );
    } else {
      next.add(
        CartItemModel(
          itemId: item.id,
          itemName: item.name,
          sellerId: item.sellerId,
          sellerName: item.sellerName,
          price: item.price,
          maxQuantity: item.quantity,
          imageUrl: item.imageUrl,
          quantity: quantity.clamp(1, item.quantity),
        ),
      );
    }
    await _persist(next);
  }

  static Future<void> updateQuantity(int itemId, int quantity) async {
    final next = List<CartItemModel>.from(items.value);
    final idx = next.indexWhere((e) => e.itemId == itemId);
    if (idx < 0) return;
    if (quantity <= 0) {
      next.removeAt(idx);
    } else {
      final cur = next[idx];
      cur.quantity = quantity.clamp(1, cur.maxQuantity);
    }
    await _persist(next);
  }

  static Future<void> removeItem(int itemId) async {
    final next = items.value.where((e) => e.itemId != itemId).toList();
    await _persist(next);
  }

  static Future<void> clear() async {
    await _persist([]);
  }
}
