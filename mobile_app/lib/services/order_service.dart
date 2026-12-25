import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class OrderModel {
  final int orderId;
  final int itemId;
  final String itemName;
  final String sellerName;
  final int quantity;
  final num unitPrice;
  final num totalPrice;
  final String status;
  final DateTime createdAt;

  const OrderModel({
    required this.orderId,
    required this.itemId,
    required this.itemName,
    required this.sellerName,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    required this.status,
    required this.createdAt,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      orderId: (json['orderId'] as num).toInt(),
      itemId: (json['itemId'] as num).toInt(),
      itemName: (json['itemName'] ?? '') as String,
      sellerName: (json['sellerName'] ?? '') as String,
      quantity: ((json['quantity'] ?? 1) as num).toInt(),
      unitPrice: (json['unitPrice'] ?? 0) as num,
      totalPrice: (json['totalPrice'] ?? 0) as num,
      status: (json['status'] ?? '') as String,
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '') as String) ??
          DateTime.now(),
    );
  }
}

class OrderService {
  static Future<OrderModel> createOrder({
    required int itemId,
    required int quantity,
    required String shippingAddress,
    required String buyerPhone,
    String? note,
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
}
