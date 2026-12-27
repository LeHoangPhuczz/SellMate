import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class WalletTxModel {
  final int transactionId;
  final int? orderId;
  final num amount;
  final String type;
  final String? note;
  final DateTime createdAt;

  const WalletTxModel({
    required this.transactionId,
    this.orderId,
    required this.amount,
    required this.type,
    this.note,
    required this.createdAt,
  });

  bool get isPositive => amount >= 0;

  String get typeLabel => switch (type) {
    'Deposit' => 'Nạp tiền',
    'Withdraw' => 'Rút tiền',
    'OrderPayment' => 'Thanh toán đơn mua',
    'OrderIncome' => 'Tiền bán hàng',
    'OrderRefund' => 'Hoàn tiền hủy đơn',
    _ => type,
  };

  factory WalletTxModel.fromJson(Map<String, dynamic> json) {
    return WalletTxModel(
      transactionId: (json['transactionId'] as num).toInt(),
      orderId: (json['orderId'] as num?)?.toInt(),
      amount: (json['amount'] ?? 0) as num,
      type: (json['type'] ?? '') as String,
      note: json['note'] as String?,
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '') as String) ??
          DateTime.now(),
    );
  }
}

class WalletOverviewModel {
  final num balance;
  final num totalIncome;
  final num totalSpent;
  final List<WalletTxModel> transactions;

  const WalletOverviewModel({
    required this.balance,
    required this.totalIncome,
    required this.totalSpent,
    required this.transactions,
  });

  factory WalletOverviewModel.fromJson(Map<String, dynamic> json) {
    return WalletOverviewModel(
      balance: (json['balance'] ?? 0) as num,
      totalIncome: (json['totalIncome'] ?? 0) as num,
      totalSpent: (json['totalSpent'] ?? 0) as num,
      transactions: ((json['transactions'] ?? []) as List<dynamic>)
          .map((e) => WalletTxModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class WalletService {
  static Future<WalletOverviewModel> getOverview() async {
    final token = await AuthService.getToken();
    if (token == null) throw Exception('Vui lòng đăng nhập để mở Ví.');

    final res = await http.get(
      Uri.parse('${AuthService.baseUrl}/api/wallet'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (res.statusCode != 200) {
      throw Exception(
        AuthService.extractError(res.body, 'Không tải được thông tin Ví.'),
      );
    }
    return WalletOverviewModel.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  static Future<WalletOverviewModel> deposit({
    required num amount,
    String? source,
  }) async {
    final token = await AuthService.getToken();
    if (token == null) throw Exception('Vui lòng đăng nhập.');

    final res = await http.post(
      Uri.parse('${AuthService.baseUrl}/api/wallet/deposit'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'amount': amount, 'source': source}),
    );

    if (res.statusCode != 200) {
      throw Exception(AuthService.extractError(res.body, 'Nạp tiền thất bại.'));
    }
    return WalletOverviewModel.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  static Future<WalletOverviewModel> withdraw({
    required num amount,
    required String bankName,
    required String bankAccount,
  }) async {
    final token = await AuthService.getToken();
    if (token == null) throw Exception('Vui lòng đăng nhập.');

    final res = await http.post(
      Uri.parse('${AuthService.baseUrl}/api/wallet/withdraw'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'amount': amount,
        'bankName': bankName.trim(),
        'bankAccount': bankAccount.trim(),
      }),
    );

    if (res.statusCode != 200) {
      throw Exception(AuthService.extractError(res.body, 'Rút tiền thất bại.'));
    }
    return WalletOverviewModel.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }
}
