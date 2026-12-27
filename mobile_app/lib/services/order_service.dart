import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/catalog_models.dart';
import 'auth_service.dart';

class OrderModel {
  final int orderId;
  final int itemId;
  final String itemName;
  final String? itemImageUrl;
  final String buyerId;
  final String buyerName;
  final String sellerId;
  final String sellerName;
  final String? sellerPhone;
  final int quantity;
  final num unitPrice;
  final num totalPrice;
  final String paymentMethod; // 'Cod' | 'Wallet'
  final bool isPaid;
  final String? shippingAddress;
  final String? buyerPhone;
  final String? note;
  final String? cancelReason;
  final String status; // Pending | Confirmed | Shipping | Completed | Cancelled
  final bool hasReviewed;
  final DateTime createdAt;
  final DateTime? confirmedAt;
  final DateTime? shippedAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;

  const OrderModel({
    required this.orderId,
    required this.itemId,
    required this.itemName,
    this.itemImageUrl,
    required this.buyerId,
    required this.buyerName,
    required this.sellerId,
    required this.sellerName,
    this.sellerPhone,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    required this.paymentMethod,
    required this.isPaid,
    this.shippingAddress,
    this.buyerPhone,
    this.note,
    this.cancelReason,
    required this.status,
    required this.hasReviewed,
    required this.createdAt,
    this.confirmedAt,
    this.shippedAt,
    this.completedAt,
    this.cancelledAt,
  });

  String get paymentMethodLabel =>
      paymentMethod == 'Wallet' ? 'Ví SellMate' : 'Thanh toán khi nhận (COD)';

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseOpt(dynamic v) =>
        v == null ? null : DateTime.tryParse(v.toString());

    return OrderModel(
      orderId: (json['orderId'] as num).toInt(),
      itemId: (json['itemId'] as num).toInt(),
      itemName: (json['itemName'] ?? '') as String,
      itemImageUrl: resolveImageUrl(json['itemImageUrl'] as String?),
      buyerId: (json['buyerId'] ?? '') as String,
      buyerName: (json['buyerName'] ?? '') as String,
      sellerId: (json['sellerId'] ?? '') as String,
      sellerName: (json['sellerName'] ?? '') as String,
      sellerPhone: json['sellerPhone'] as String?,
      quantity: ((json['quantity'] ?? 1) as num).toInt(),
      unitPrice: (json['unitPrice'] ?? 0) as num,
      totalPrice: (json['totalPrice'] ?? 0) as num,
      paymentMethod: (json['paymentMethod'] ?? 'Cod') as String,
      isPaid: (json['isPaid'] ?? false) as bool,
      shippingAddress: json['shippingAddress'] as String?,
      buyerPhone: json['buyerPhone'] as String?,
      note: json['note'] as String?,
      cancelReason: json['cancelReason'] as String?,
      status: (json['status'] ?? '') as String,
      hasReviewed: (json['hasReviewed'] ?? false) as bool,
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '') as String) ??
          DateTime.now(),
      confirmedAt: parseOpt(json['confirmedAt']),
      shippedAt: parseOpt(json['shippedAt']),
      completedAt: parseOpt(json['completedAt']),
      cancelledAt: parseOpt(json['cancelledAt']),
    );
  }
}

class OrderService {
  // paymentMethod: 1 = COD, 2 = Wallet
  static Future<OrderModel> createOrder({
    required int itemId,
    required int quantity,
    required String shippingAddress,
    required String buyerPhone,
    String? note,
    int paymentMethod = 1,
  }) async {
    final token = await AuthService.getToken();
    if (token == null) {
      throw Exception('Vui lòng đăng nhập để mua sản phẩm.');
    }

    final res = await http.post(
      Uri.parse('${AuthService.baseUrl}/api/orders'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'itemId': itemId,
        'quantity': quantity,
        'shippingAddress': shippingAddress.trim(),
        'buyerPhone': buyerPhone.trim(),
        'note': note?.trim().isEmpty == true ? null : note?.trim(),
        'paymentMethod': paymentMethod,
      }),
    );

    if (res.statusCode == 401) {
      throw Exception('Phiên đăng nhập hết hạn. Vui lòng đăng nhập lại.');
    }
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception(
        AuthService.extractError(
          res.body,
          'Không thể đặt mua sản phẩm (${res.statusCode}).',
        ),
      );
    }

    return OrderModel.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  static Future<List<OrderModel>> checkoutCart({
    required List<Map<String, int>> items,
    required String shippingAddress,
    required String buyerPhone,
    String? note,
    int paymentMethod = 1,
  }) async {
    final token = await AuthService.getToken();
    if (token == null) {
      throw Exception('Vui lòng đăng nhập để đặt hàng.');
    }

    final res = await http.post(
      Uri.parse('${AuthService.baseUrl}/api/orders/checkout'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'items': items,
        'shippingAddress': shippingAddress.trim(),
        'buyerPhone': buyerPhone.trim(),
        'note': note?.trim().isEmpty == true ? null : note?.trim(),
        'paymentMethod': paymentMethod,
      }),
    );

    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception(
        AuthService.extractError(res.body, 'Không thể thanh toán giỏ hàng.'),
      );
    }

    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<List<OrderModel>> getMyPurchases() async {
    final token = await AuthService.getToken();
    if (token == null) return [];

    final res = await http.get(
      Uri.parse('${AuthService.baseUrl}/api/orders/my'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 200) {
      throw Exception('Không tải được danh sách đơn mua.');
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<List<OrderModel>> getMySales() async {
    final token = await AuthService.getToken();
    if (token == null) return [];

    final res = await http.get(
      Uri.parse('${AuthService.baseUrl}/api/orders/my-sales'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 200) {
      throw Exception('Không tải được danh sách đơn bán.');
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<OrderModel> confirmOrder(int orderId) =>
      _postAction(orderId, 'confirm', 'Không thể xác nhận đơn hàng.');

  static Future<OrderModel> shipOrder(int orderId) =>
      _postAction(orderId, 'ship', 'Không thể cập nhật giao hàng.');

  static Future<OrderModel> completeOrder(int orderId) =>
      _postAction(orderId, 'complete', 'Không thể xác nhận đã nhận hàng.');

  static Future<OrderModel> cancelOrder(int orderId, {String? reason}) async {
    final token = await AuthService.getToken();
    if (token == null) throw Exception('Vui lòng đăng nhập.');

    final res = await http.post(
      Uri.parse('${AuthService.baseUrl}/api/orders/$orderId/cancel'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'reason': reason}),
    );

    if (res.statusCode != 200) {
      throw Exception(
        AuthService.extractError(res.body, 'Không thể hủy đơn hàng.'),
      );
    }
    return OrderModel.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  static Future<OrderModel> _postAction(
    int orderId,
    String action,
    String fallbackError,
  ) async {
    final token = await AuthService.getToken();
    if (token == null) throw Exception('Vui lòng đăng nhập.');

    final res = await http.post(
      Uri.parse('${AuthService.baseUrl}/api/orders/$orderId/$action'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (res.statusCode != 200) {
      throw Exception(AuthService.extractError(res.body, fallbackError));
    }
    return OrderModel.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }
}
