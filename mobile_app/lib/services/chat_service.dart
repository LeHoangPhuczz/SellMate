import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class ChatMessageModel {
  final int messageId;
  final int orderId;
  final String senderId;
  final String senderName;
  final String content;
  final DateTime createdAt;

  const ChatMessageModel({
    required this.messageId,
    required this.orderId,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.createdAt,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      messageId: (json['messageId'] as num).toInt(),
      orderId: (json['orderId'] as num).toInt(),
      senderId: (json['senderId'] ?? '') as String,
      senderName: (json['senderName'] ?? '') as String,
      content: (json['content'] ?? '') as String,
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '') as String) ??
          DateTime.now(),
    );
  }
}

class ChatService {
  static Future<List<ChatMessageModel>> getOrderMessages(int orderId) async {
    final token = await AuthService.getToken();
    if (token == null) throw Exception('Vui lòng đăng nhập.');

    final res = await http.get(
      Uri.parse('${AuthService.baseUrl}/api/chat/orders/$orderId'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 200) {
      throw Exception(
        AuthService.extractError(res.body, 'Không tải được tin nhắn.'),
      );
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .map((e) => ChatMessageModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<ChatMessageModel> sendOrderMessage(
    int orderId,
    String content,
  ) async {
    final token = await AuthService.getToken();
    if (token == null) throw Exception('Vui lòng đăng nhập.');

    final res = await http.post(
      Uri.parse('${AuthService.baseUrl}/api/chat/orders/$orderId'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'content': content.trim()}),
    );
    if (res.statusCode != 200) {
      throw Exception(
        AuthService.extractError(res.body, 'Không thể gửi tin nhắn.'),
      );
    }
    return ChatMessageModel.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }
}
