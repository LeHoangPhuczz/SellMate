import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/catalog_models.dart';
import 'auth_service.dart';

class ReviewModel {
  final int reviewId;
  final int orderId;
  final int itemId;
  final String itemName;
  final String? itemImageUrl;
  final String reviewerName;
  final int rating;
  final String? comment;
  final DateTime createdAt;

  const ReviewModel({
    required this.reviewId,
    required this.orderId,
    required this.itemId,
    required this.itemName,
    this.itemImageUrl,
    required this.reviewerName,
    required this.rating,
    this.comment,
    required this.createdAt,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      reviewId: (json['reviewId'] as num).toInt(),
      orderId: (json['orderId'] as num).toInt(),
      itemId: (json['itemId'] as num).toInt(),
      itemName: (json['itemName'] ?? '') as String,
      itemImageUrl: resolveImageUrl(json['itemImageUrl'] as String?),
      reviewerName: (json['reviewerName'] ?? '') as String,
      rating: ((json['rating'] ?? 5) as num).toInt(),
      comment: json['comment'] as String?,
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '') as String) ??
          DateTime.now(),
    );
  }
}

class SellerProfileModel {
  final String sellerId;
  final String fullName;
  final String? phoneNumber;
  final String? avatarUrl;
  final String? bio;
  final DateTime joinedAt;
  final int activeItemsCount;
  final int soldOrdersCount;
  final double averageRating;
  final int totalReviews;
  final int positiveCount;
  final int neutralCount;
  final int negativeCount;
  final List<ReviewModel> reviews;

  const SellerProfileModel({
    required this.sellerId,
    required this.fullName,
    this.phoneNumber,
    this.avatarUrl,
    this.bio,
    required this.joinedAt,
    required this.activeItemsCount,
    required this.soldOrdersCount,
    required this.averageRating,
    required this.totalReviews,
    required this.positiveCount,
    required this.neutralCount,
    required this.negativeCount,
    required this.reviews,
  });

  int get positivePercent =>
      totalReviews == 0 ? 100 : ((positiveCount / totalReviews) * 100).round();

  factory SellerProfileModel.fromJson(Map<String, dynamic> json) {
    return SellerProfileModel(
      sellerId: (json['sellerId'] ?? '') as String,
      fullName: (json['fullName'] ?? '') as String,
      phoneNumber: json['phoneNumber'] as String?,
      avatarUrl: resolveImageUrl(json['avatarUrl'] as String?),
      bio: json['bio'] as String?,
      joinedAt:
          DateTime.tryParse((json['joinedAt'] ?? '') as String) ??
          DateTime.now(),
      activeItemsCount: ((json['activeItemsCount'] ?? 0) as num).toInt(),
      soldOrdersCount: ((json['soldOrdersCount'] ?? 0) as num).toInt(),
      averageRating: ((json['averageRating'] ?? 0) as num).toDouble(),
      totalReviews: ((json['totalReviews'] ?? 0) as num).toInt(),
      positiveCount: ((json['positiveCount'] ?? 0) as num).toInt(),
      neutralCount: ((json['neutralCount'] ?? 0) as num).toInt(),
      negativeCount: ((json['negativeCount'] ?? 0) as num).toInt(),
      reviews: ((json['reviews'] ?? []) as List<dynamic>)
          .map((e) => ReviewModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ReviewService {
  static Future<SellerProfileModel> getSellerProfile(String sellerId) async {
    final res = await http.get(
      Uri.parse('${AuthService.baseUrl}/api/reviews/seller/$sellerId'),
    );
    if (res.statusCode != 200) {
      throw Exception('Không tải được hồ sơ người bán.');
    }
    return SellerProfileModel.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  static Future<ReviewModel> createReview({
    required int orderId,
    required int rating,
    String? comment,
  }) async {
    final token = await AuthService.getToken();
    if (token == null) throw Exception('Vui lòng đăng nhập để đánh giá.');

    final res = await http.post(
      Uri.parse('${AuthService.baseUrl}/api/reviews'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'orderId': orderId,
        'rating': rating,
        'comment': comment?.trim().isEmpty == true ? null : comment?.trim(),
      }),
    );

    if (res.statusCode != 200) {
      throw Exception(
        AuthService.extractError(res.body, 'Không thể gửi đánh giá.'),
      );
    }
    return ReviewModel.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }
}
