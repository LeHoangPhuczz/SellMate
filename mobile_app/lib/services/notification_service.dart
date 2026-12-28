import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class NotificationModel {
  final int notificationId;
  final String title;
  final String message;
  final String type;
  final int? relatedId;
  final bool isRead;
  final DateTime createdAt;

  const NotificationModel({
    required this.notificationId,
    required this.title,
    required this.message,
    required this.type,
    this.relatedId,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      notificationId: (json['notificationId'] as num).toInt(),
      title: (json['title'] ?? '') as String,
      message: (json['message'] ?? '') as String,
      type: (json['type'] ?? 'System') as String,
      relatedId: (json['relatedId'] as num?)?.toInt(),
      isRead: (json['isRead'] ?? false) as bool,
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '') as String) ??
          DateTime.now(),
    );
  }
}

class NotificationService {
  static final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);

  static Future<void> refreshUnreadCount() async {
    final token = await AuthService.getToken();
    if (token == null) {
      unreadCount.value = 0;
      return;
    }
    try {
      final res = await http.get(
        Uri.parse('${AuthService.baseUrl}/api/notifications/unread-count'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        unreadCount.value = ((data['count'] ?? 0) as num).toInt();
      }
    } catch (_) {}
  }

  static Future<List<NotificationModel>> getMyNotifications() async {
    final token = await AuthService.getToken();
    if (token == null) return [];

    final res = await http.get(
      Uri.parse('${AuthService.baseUrl}/api/notifications'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 200) {
      throw Exception('Không tải được danh sách thông báo.');
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> markAllRead() async {
    final token = await AuthService.getToken();
    if (token == null) return;

    await http.post(
      Uri.parse('${AuthService.baseUrl}/api/notifications/mark-all-read'),
      headers: {'Authorization': 'Bearer $token'},
    );
    unreadCount.value = 0;
  }
}
