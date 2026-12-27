import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/catalog_models.dart';
import 'auth_service.dart';

class CatalogService {
  static String toRelativeUrl(String url) {
    if (url.startsWith(AuthService.baseUrl)) {
      return url.substring(AuthService.baseUrl.length);
    }
    return url;
  }

  static Future<List<CategoryModel>> getCategories() async {
    final res = await http.get(
      Uri.parse('${AuthService.baseUrl}/api/categories'),
    );
    if (res.statusCode != 200) {
      throw Exception('Không tải được danh mục (${res.statusCode}).');
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<List<ItemModel>> getItems({
    int? categoryId,
    String? search,
    String? province,
    String? sellerId,
  }) async {
    final queryParams = <String, String>{};
    if (categoryId != null) queryParams['categoryId'] = categoryId.toString();
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (province != null && province.trim().isNotEmpty) {
      queryParams['province'] = province.trim();
    }
    if (sellerId != null && sellerId.trim().isNotEmpty) {
      queryParams['sellerId'] = sellerId.trim();
    }

    final uri = Uri.parse('${AuthService.baseUrl}/api/items').replace(
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );
    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('Không tải được danh sách sản phẩm (${res.statusCode}).');
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .map((e) => ItemModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<List<ItemModel>> getMyItems() async {
    final token = await AuthService.getToken();
    if (token == null) {
      throw Exception('Vui lòng đăng nhập để xem tin đăng của bạn.');
    }

    final res = await http.get(
      Uri.parse('${AuthService.baseUrl}/api/items/my'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (res.statusCode == 401) {
      throw Exception('Phiên đăng nhập hết hạn. Vui lòng đăng nhập lại.');
    }
    if (res.statusCode != 200) {
      throw Exception('Không tải được tin đăng của bạn (${res.statusCode}).');
    }

    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .map((e) => ItemModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<ItemModel> getItemById(int id) async {
    final res = await http.get(
      Uri.parse('${AuthService.baseUrl}/api/items/$id'),
    );
    if (res.statusCode == 404) {
      throw Exception('Sản phẩm không còn tồn tại.');
    }
    if (res.statusCode != 200) {
      throw Exception('Không tải được chi tiết sản phẩm (${res.statusCode}).');
    }
    return ItemModel.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  static Future<List<String>> uploadImages(List<String> filePaths) async {
    if (filePaths.isEmpty) return [];

    final token = await AuthService.getToken();
    if (token == null) {
      throw Exception('Vui lòng đăng nhập để tải ảnh lên.');
    }

    final uri = Uri.parse('${AuthService.baseUrl}/api/items/upload-images');
    final request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $token';

    for (final path in filePaths.take(10)) {
      request.files.add(await http.MultipartFile.fromPath('files', path));
    }

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);

    if (res.statusCode == 401) {
      throw Exception('Phiên đăng nhập hết hạn. Vui lòng đăng nhập lại.');
    }
    if (res.statusCode != 200) {
      throw Exception(
        AuthService.extractError(
          res.body,
          'Không thể tải ảnh lên (${res.statusCode}).',
        ),
      );
    }

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final urls = (decoded['imageUrls'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();
    return urls;
  }

  static Future<ItemModel> createItem({
    required String itemName,
    String? brand,
    String? description,
    String? knownDefects,
    required num price,
    num? originalPrice,
    required bool isNegotiable,
    required int quantity,
    required int condition,
    String? province,
    String? area,
    required int categoryId,
    List<String> imageUrls = const [],
  }) async {
    final token = await AuthService.getToken();
    if (token == null) {
      throw Exception('Vui lòng đăng nhập để đăng bán sản phẩm.');
    }

    final res = await http.post(
      Uri.parse('${AuthService.baseUrl}/api/items'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'itemName': itemName.trim(),
        'brand': brand?.trim().isEmpty == true ? null : brand?.trim(),
        'description':
            description?.trim().isEmpty == true ? null : description?.trim(),
        'knownDefects':
            knownDefects?.trim().isEmpty == true ? null : knownDefects?.trim(),
        'price': price,
        'originalPrice': originalPrice,
        'isNegotiable': isNegotiable,
        'quantity': quantity,
        'condition': condition,
        'province': province?.trim().isEmpty == true ? null : province?.trim(),
        'area': area?.trim().isEmpty == true ? null : area?.trim(),
        'categoryId': categoryId,
        'imageUrls': imageUrls.map(toRelativeUrl).toList(),
      }),
    );

    if (res.statusCode == 401) {
      throw Exception('Phiên đăng nhập hết hạn. Vui lòng đăng nhập lại.');
    }
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception(
        AuthService.extractError(
          res.body,
          'Không thể đăng bán sản phẩm (${res.statusCode}).',
        ),
      );
    }

    return ItemModel.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  static Future<ItemModel> updateItem({
    required int itemId,
    required String itemName,
    String? brand,
    String? description,
    String? knownDefects,
    required num price,
    num? originalPrice,
    required bool isNegotiable,
    required int quantity,
    required int condition,
    String? province,
    String? area,
    required int categoryId,
    required List<String> imageUrls,
  }) async {
    final token = await AuthService.getToken();
    if (token == null) {
      throw Exception('Vui lòng đăng nhập để chỉnh sửa tin đăng.');
    }

    final res = await http.put(
      Uri.parse('${AuthService.baseUrl}/api/items/$itemId'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'itemName': itemName.trim(),
        'brand': brand?.trim().isEmpty == true ? null : brand?.trim(),
        'description':
            description?.trim().isEmpty == true ? null : description?.trim(),
        'knownDefects':
            knownDefects?.trim().isEmpty == true ? null : knownDefects?.trim(),
        'price': price,
        'originalPrice': originalPrice,
        'isNegotiable': isNegotiable,
        'quantity': quantity,
        'condition': condition,
        'province': province?.trim().isEmpty == true ? null : province?.trim(),
        'area': area?.trim().isEmpty == true ? null : area?.trim(),
        'categoryId': categoryId,
        'imageUrls': imageUrls.map(toRelativeUrl).toList(),
      }),
    );

    if (res.statusCode != 200) {
      throw Exception(
        AuthService.extractError(res.body, 'Không thể cập nhật tin đăng.'),
      );
    }

    return ItemModel.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  static Future<ItemModel> toggleVisibility(int itemId) async {
    final token = await AuthService.getToken();
    if (token == null) throw Exception('Vui lòng đăng nhập.');

    final res = await http.patch(
      Uri.parse('${AuthService.baseUrl}/api/items/$itemId/toggle-visibility'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (res.statusCode != 200) {
      throw Exception(
        AuthService.extractError(res.body, 'Không thể đổi trạng thái tin.'),
      );
    }

    return ItemModel.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  static Future<void> deleteItem(int itemId) async {
    final token = await AuthService.getToken();
    if (token == null) throw Exception('Vui lòng đăng nhập.');

    final res = await http.delete(
      Uri.parse('${AuthService.baseUrl}/api/items/$itemId'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (res.statusCode != 200) {
      throw Exception(
        AuthService.extractError(res.body, 'Không thể xóa tin đăng.'),
      );
    }
  }
}
