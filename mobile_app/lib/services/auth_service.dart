import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/catalog_models.dart';

class UserProfileModel {
  final String userId;
  final String fullName;
  final String email;
  final String? phoneNumber;
  final String? address;
  final String? bio;
  final String? avatarUrl;
  final DateTime createdAt;
  final num walletBalance;
  final int activeItemsCount;
  final int soldOrdersCount;
  final int pendingSalesCount;
  final int purchaseOrdersCount;
  final int favoritesCount;

  const UserProfileModel({
    required this.userId,
    required this.fullName,
    required this.email,
    this.phoneNumber,
    this.address,
    this.bio,
    this.avatarUrl,
    required this.createdAt,
    required this.walletBalance,
    required this.activeItemsCount,
    required this.soldOrdersCount,
    required this.pendingSalesCount,
    required this.purchaseOrdersCount,
    required this.favoritesCount,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      userId: (json['userId'] ?? '') as String,
      fullName: (json['fullName'] ?? '') as String,
      email: (json['email'] ?? '') as String,
      phoneNumber: json['phoneNumber'] as String?,
      address: json['address'] as String?,
      bio: json['bio'] as String?,
      avatarUrl: resolveImageUrl(json['avatarUrl'] as String?),
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '') as String) ??
          DateTime.now(),
      walletBalance: (json['walletBalance'] ?? 0) as num,
      activeItemsCount: ((json['activeItemsCount'] ?? 0) as num).toInt(),
      soldOrdersCount: ((json['soldOrdersCount'] ?? 0) as num).toInt(),
      pendingSalesCount: ((json['pendingSalesCount'] ?? 0) as num).toInt(),
      purchaseOrdersCount: ((json['purchaseOrdersCount'] ?? 0) as num).toInt(),
      favoritesCount: ((json['favoritesCount'] ?? 0) as num).toInt(),
    );
  }
}

class AuthService {
  // Cổng HTTP của Project.Api (10.0.2.2 trỏ về máy host từ máy ảo Android)
  static const String baseUrl = 'http://10.0.2.2:5091';

  static Future<String?> register({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'fullName': fullName.trim(),
        'email': email.trim(),
        'phoneNumber': phoneNumber.trim(),
        'password': password,
      }),
    );

    if (res.statusCode == 200) return null;
    return _extractError(res.body, 'Đăng ký thất bại.');
  }

  static Future<String?> login({
    required String email,
    required String password,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email.trim(), 'password': password}),
    );

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', data['token'] ?? '');
      await prefs.setString('userId', data['userId'] ?? '');
      await prefs.setString('fullName', data['fullName'] ?? '');
      await prefs.setString('email', data['email'] ?? '');
      return null;
    }

    return _extractError(res.body, 'Đăng nhập thất bại.');
  }

  static Future<UserProfileModel> getProfile() async {
    final token = await getToken();
    if (token == null) {
      throw Exception('Vui lòng đăng nhập để xem hồ sơ.');
    }

    final res = await http.get(
      Uri.parse('$baseUrl/api/auth/me'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (res.statusCode == 401) {
      await logout();
      throw Exception('Phiên đăng nhập hết hạn. Vui lòng đăng nhập lại.');
    }
    if (res.statusCode != 200) {
      throw Exception(_extractError(res.body, 'Không tải được hồ sơ.'));
    }

    final profile = UserProfileModel.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fullName', profile.fullName);
    return profile;
  }

  static Future<UserProfileModel> updateProfile({
    required String fullName,
    String? phoneNumber,
    String? address,
    String? bio,
    String? avatarUrl,
  }) async {
    final token = await getToken();
    if (token == null) {
      throw Exception('Vui lòng đăng nhập.');
    }

    final res = await http.put(
      Uri.parse('$baseUrl/api/auth/me'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'fullName': fullName.trim(),
        'phoneNumber':
            phoneNumber?.trim().isEmpty == true ? null : phoneNumber?.trim(),
        'address': address?.trim().isEmpty == true ? null : address?.trim(),
        'bio': bio?.trim().isEmpty == true ? null : bio?.trim(),
        'avatarUrl': avatarUrl,
      }),
    );

    if (res.statusCode != 200) {
      throw Exception(_extractError(res.body, 'Không thể cập nhật hồ sơ.'));
    }

    final profile = UserProfileModel.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fullName', profile.fullName);
    return profile;
  }

  static Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final token = await getToken();
    if (token == null) throw Exception('Vui lòng đăng nhập.');

    final res = await http.post(
      Uri.parse('$baseUrl/api/auth/change-password'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      }),
    );

    if (res.statusCode != 200) {
      throw Exception(_extractError(res.body, 'Đổi mật khẩu thất bại.'));
    }
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    return token != null && token.isNotEmpty;
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    return (token != null && token.isNotEmpty) ? token : null;
  }

  static Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('userId');
    return (id != null && id.isNotEmpty) ? id : null;
  }

  static Future<String> getSavedName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('fullName') ?? 'Người dùng';
  }

  static Future<String> getSavedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('email') ?? '';
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('userId');
    await prefs.remove('fullName');
    await prefs.remove('email');
  }

  static String extractError(String body, String fallback) {
    return _extractError(body, fallback);
  }

  static String _extractError(String body, String fallback) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return fallback;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is String) return decoded;
      if (decoded is Map && decoded['errors'] is Map) {
        final first = (decoded['errors'] as Map).values.first;
        if (first is List && first.isNotEmpty) return first.first.toString();
      }
      if (decoded is Map && decoded['title'] != null) {
        return decoded['title'].toString();
      }
    } catch (_) {
      return trimmed.replaceAll('"', '');
    }
    return fallback;
  }
}
