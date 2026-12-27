import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/catalog_models.dart';
import 'auth_service.dart';

class FavoriteService {
  static final ValueNotifier<Set<int>> favoriteIds = ValueNotifier<Set<int>>({});

  static Future<void> refreshIds() async {
    final token = await AuthService.getToken();
    if (token == null) {
      favoriteIds.value = {};
      return;
    }

    try {
      final res = await http.get(
        Uri.parse('${AuthService.baseUrl}/api/favorites/ids'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List<dynamic>;
        favoriteIds.value = list.map((e) => (e as num).toInt()).toSet();
      }
    } catch (_) {
      // Bỏ qua lỗi mạng nền
    }
  }

  static Future<List<ItemModel>> getFavorites() async {
    final token = await AuthService.getToken();
    if (token == null) return [];

    final res = await http.get(
      Uri.parse('${AuthService.baseUrl}/api/favorites'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (res.statusCode != 200) {
      throw Exception('Không tải được danh sách yêu thích.');
    }

    final list = jsonDecode(res.body) as List<dynamic>;
    final items = list
        .map((e) => ItemModel.fromJson(e as Map<String, dynamic>))
        .toList();
    favoriteIds.value = items.map((e) => e.id).toSet();
    return items;
  }

  static Future<bool> toggleFavorite(int itemId) async {
    final token = await AuthService.getToken();
    if (token == null) {
      throw Exception('Vui lòng đăng nhập để lưu sản phẩm yêu thích.');
    }

    final res = await http.post(
      Uri.parse('${AuthService.baseUrl}/api/favorites/$itemId/toggle'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (res.statusCode != 200) {
      throw Exception(
        AuthService.extractError(res.body, 'Không thể cập nhật yêu thích.'),
      );
    }

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final isFav = (decoded['isFavorite'] ?? false) as bool;
    final next = Set<int>.from(favoriteIds.value);
    if (isFav) {
      next.add(itemId);
    } else {
      next.remove(itemId);
    }
    favoriteIds.value = next;
    return isFav;
  }
}
