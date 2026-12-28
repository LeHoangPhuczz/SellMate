import 'package:flutter/material.dart';
import '../models/catalog_models.dart';
import '../services/auth_service.dart';
import '../services/catalog_service.dart';
import '../services/order_service.dart';
import '../services/review_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_widgets.dart';
import 'item_detail_screen.dart';
import 'order_chat_screen.dart';
import 'welcome_screen.dart';

class OrdersScreen extends StatefulWidget {
  final VoidCallback? onPendingChanged;

  const OrdersScreen({super.key, this.onPendingChanged});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  bool _isLoggedIn = false;
  bool _loading = true;
  int _roleTab = 0; // 0 = Đơn tôi mua, 1 = Đơn khách đặt
  String _statusFilter = 'ALL'; // ALL | ACTION | Pending | Shipping | Completed | Cancelled

  List<OrderModel> _purchases = [];
  List<OrderModel> _sales = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
    });
    final loggedIn = await AuthService.isLoggedIn();
    if (!loggedIn) {
      if (!mounted) return;
      setState(() {
        _isLoggedIn = false;
        _purchases = [];
        _sales = [];
        _loading = false;
      });
      return;
    }

    try {
      final results = await Future.wait<List<OrderModel>>([
        OrderService.getMyPurchases(),
        OrderService.getMySales(),
      ]);
      if (!mounted) return;
      setState(() {
        _isLoggedIn = true;
        _purchases = results[0];
        _sales = results[1];
      });
      widget.onPendingChanged?.call();
    } catch (_) {
      // Giữ danh sách hiện tại
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  bool _needsAction(OrderModel o, {required bool isSellerView}) {
    if (isSellerView) {
      return o.status == 'Pending' || o.status == 'Confirmed';
    }
    return o.status == 'Shipping' ||
        (o.status == 'Completed' && !o.hasReviewed);
  }

  int get _buyerActionCount =>
      _purchases.where((o) => _needsAction(o, isSellerView: false)).length;

  int get _sellerActionCount =>
      _sales.where((o) => _needsAction(o, isSellerView: true)).length;

  List<OrderModel> get _activeList {
    final isSeller = _roleTab == 1;
    final src = isSeller ? _sales : _purchases;
    final filtered = src.where((o) {
      return switch (_statusFilter) {
        'ACTION' => _needsAction(o, isSellerView: isSeller),
        'Pending' => o.status == 'Pending' || o.status == 'Confirmed',
        'Shipping' => o.status == 'Shipping',
        'Completed' => o.status == 'Completed',
        'Cancelled' => o.status == 'Cancelled',
        _ => true,
      };
    }).toList();

    // Ưu tiên đẩy các đơn cần xử lý lên đầu khi ở tab Tất cả
    if (_statusFilter == 'ALL') {
      filtered.sort((a, b) {
        final aAct = _needsAction(a, isSellerView: isSeller) ? 0 : 1;
        final bAct = _needsAction(b, isSellerView: isSeller) ? 0 : 1;
        if (aAct != bAct) return aAct.compareTo(bAct);
        return b.createdAt.compareTo(a.createdAt);
      });
    }
    return filtered;
  }

  Future<void> _runOrderAction(Future<OrderModel> Function() fn, String okMsg) async {
    try {
      await fn();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(okMsg), backgroundColor: AppColors.success),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _confirmCancel(OrderModel order) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hủy đơn #${order.orderId}?'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Lý do hủy (tùy chọn)',
            hintText: 'Vd: Đổi ý / Hết hàng...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Đóng'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận hủy'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _runOrderAction(
        () => OrderService.cancelOrder(order.orderId, reason: reasonCtrl.text),
        'Đã hủy đơn #${order.orderId}.',
      );
    }
  }

  Future<void> _openReviewSheet(OrderModel order) async {
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ReviewOrderSheet(order: order),
    );
    if (submitted == true) {
      await _load();
    }
  }

  Future<void> _reBuy(OrderModel order) async {
    try {
      final item = await CatalogService.getItemById(order.itemId);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ItemDetailScreen(item: item)),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _openDetailSheet(OrderModel o, bool isSellerView) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _OrderDetailSheet(order: o, isSellerView: isSellerView),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoggedIn && !_loading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text(
            'Đơn hàng',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(pagePadding),
            child: EmptyStateCard(
              icon: Icons.receipt_long_outlined,
              title: 'Đăng nhập để quản lý đơn hàng',
              subtitle:
                  'Theo dõi đơn bạn đã đặt mua và các đơn khách đặt mua sản phẩm của bạn.',
              actionLabel: 'Đăng nhập ngay',
              onAction: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                );
                await _load();
              },
            ),
          ),
        ),
      );
    }

    final isSeller = _roleTab == 1;
    final currentActionCount = isSeller ? _sellerActionCount : _buyerActionCount;
    final list = _activeList;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Đơn hàng',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          // Segmented switcher: Đơn tôi mua / Đơn khách đặt
          Padding(
            padding: const EdgeInsets.fromLTRB(pagePadding, 4, pagePadding, 10),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _RoleSegmentBtn(
                      label: 'Đơn tôi mua',
                      badgeCount: _buyerActionCount,
                      selected: _roleTab == 0,
                      onTap: () => setState(() {
                        _roleTab = 0;
                        _statusFilter = 'ALL';
                      }),
                    ),
                  ),
                  Expanded(
                    child: _RoleSegmentBtn(
                      label: 'Đơn khách đặt',
                      badgeCount: _sellerActionCount,
                      selected: _roleTab == 1,
                      onTap: () => setState(() {
                        _roleTab = 1;
                        _statusFilter = 'ALL';
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Banner nhắc đơn cần xử lý ngay
          if (currentActionCount > 0 && _statusFilter != 'ACTION')
            Padding(
              padding: const EdgeInsets.fromLTRB(pagePadding, 0, pagePadding, 10),
              child: InkWell(
                onTap: () => setState(() => _statusFilter = 'ACTION'),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Bạn có $currentActionCount đơn cần xử lý',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                      const Text(
                        'Lọc ngay',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Bộ lọc trạng thái
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: pagePadding),
              children: [
                for (final (key, label) in [
                  ('ALL', 'Tất cả (${(isSeller ? _sales : _purchases).length})'),
                  if (currentActionCount > 0)
                    ('ACTION', 'Cần xử lý ($currentActionCount)'),
                  ('Pending', 'Chờ xác nhận'),
                  ('Shipping', 'Đang giao'),
                  ('Completed', 'Hoàn tất'),
                  ('Cancelled', 'Đã hủy'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => setState(() => _statusFilter = key),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _statusFilter == key
                              ? AppColors.primary
                              : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _statusFilter == key
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _statusFilter == key
                                ? Colors.white
                                : AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: _load,
                    child: list.isEmpty
                        ? ListView(
                            padding: const EdgeInsets.all(pagePadding),
                            children: [
                              const SizedBox(height: 48),
                              EmptyStateCard(
                                icon: Icons.inbox_outlined,
                                title: isSeller
                                    ? 'Chưa có đơn khách đặt'
                                    : 'Chưa có đơn mua nào',
                                subtitle: isSeller
                                    ? 'Khi có người đặt mua sản phẩm bạn đăng bán, đơn hàng sẽ hiển thị tại đây.'
                                    : 'Các đơn hàng bạn đặt mua sẽ hiển thị đầy đủ tiến trình tại đây.',
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(
                              pagePadding,
                              4,
                              pagePadding,
                              24,
                            ),
                            itemCount: list.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, i) =>
                                _buildOrderCard(list[i], isSeller),
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(OrderModel o, bool isSeller) {
    final urgent = _needsAction(o, isSellerView: isSeller);

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: urgent
              ? AppColors.primary.withValues(alpha: 0.45)
              : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openDetailSheet(o, isSeller),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (urgent) ...[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      isSeller
                          ? 'Người mua: ${o.buyerName}'
                          : 'Người bán: ${o.sellerName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                    Text(
                      '#${o.orderId}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OrderChatScreen(
                            orderId: o.orderId,
                            itemName: o.itemName,
                            peerName: isSeller ? o.buyerName : o.sellerName,
                          ),
                        ),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 15,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Nhắn tin',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 64,
                      height: 64,
                      child: NetworkOrFallbackImage(
                        imageUrl: o.itemImageUrl,
                        iconSize: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          o.itemName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'SL: x${o.quantity} · ${o.paymentMethod == 'Wallet' ? 'Ví SellMate' : 'COD'}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        OrderStatusBadge(status: o.status),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tổng thanh toán',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.muted,
                          ),
                        ),
                        Text(
                          formatVnd(o.totalPrice),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ..._buildActionButtons(o, isSeller),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildActionButtons(OrderModel o, bool isSeller) {
    if (isSeller) {
      if (o.status == 'Pending') {
        return [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
            ),
            onPressed: () => _confirmCancel(o),
            child: const Text('Từ chối', style: TextStyle(fontSize: 13)),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            onPressed: () => _runOrderAction(
              () => OrderService.confirmOrder(o.orderId),
              'Đã xác nhận đơn #${o.orderId}.',
            ),
            child: const Text('Xác nhận', style: TextStyle(fontSize: 13)),
          ),
        ];
      }
      if (o.status == 'Confirmed') {
        return [
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            onPressed: () => _runOrderAction(
              () => OrderService.shipOrder(o.orderId),
              'Đã chuyển đơn #${o.orderId} sang Đang giao hàng.',
            ),
            icon: const Icon(Icons.local_shipping_outlined, size: 16),
            label: const Text('Giao hàng', style: TextStyle(fontSize: 13)),
          ),
        ];
      }
      return [
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          onPressed: () => _openDetailSheet(o, isSeller),
          child: const Text('Chi tiết', style: TextStyle(fontSize: 13)),
        ),
      ];
    }

    // Phía người mua
    if (o.status == 'Pending') {
      return [
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            foregroundColor: AppColors.error,
            side: const BorderSide(color: AppColors.error),
          ),
          onPressed: () => _confirmCancel(o),
          child: const Text('Hủy đơn', style: TextStyle(fontSize: 13)),
        ),
      ];
    }
    if (o.status == 'Shipping' || o.status == 'Confirmed') {
      return [
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          onPressed: () => _runOrderAction(
            () => OrderService.completeOrder(o.orderId),
            'Đã xác nhận nhận hàng! Cảm ơn bạn đã mua sắm.',
          ),
          child: const Text('Đã nhận hàng', style: TextStyle(fontSize: 13)),
        ),
      ];
    }
    if (o.status == 'Completed') {
      return [
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          onPressed: () => _reBuy(o),
          child: const Text('Mua lại', style: TextStyle(fontSize: 13)),
        ),
        if (!o.hasReviewed) ...[
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            onPressed: () => _openReviewSheet(o),
            child: const Text('Đánh giá', style: TextStyle(fontSize: 13)),
          ),
        ],
      ];
    }
    if (o.status == 'Cancelled') {
      return [
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          onPressed: () => _reBuy(o),
          child: const Text('Mua lại', style: TextStyle(fontSize: 13)),
        ),
      ];
    }
    return [];
  }
}

class _RoleSegmentBtn extends StatelessWidget {
  final String label;
  final int badgeCount;
  final bool selected;
  final VoidCallback onTap;

  const _RoleSegmentBtn({
    required this.label,
    required this.badgeCount,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.ink,
              ),
            ),
            if (badgeCount > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.error,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OrderDetailSheet extends StatelessWidget {
  final OrderModel order;
  final bool isSellerView;

  const _OrderDetailSheet({required this.order, required this.isSellerView});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Chi tiết đơn hàng #${order.orderId}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  OrderStatusBadge(status: order.status),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _InfoLine('Sản phẩm', order.itemName),
                    _InfoLine(
                      'Đơn giá × Số lượng',
                      '${formatVnd(order.unitPrice)} × ${order.quantity}',
                    ),
                    _InfoLine('Tổng tiền', formatVnd(order.totalPrice)),
                    _InfoLine('Thanh toán', order.paymentMethodLabel),
                    _InfoLine(
                      'Trạng thái thu tiền',
                      order.isPaid ? 'Đã thanh toán' : 'Thu khi nhận hàng',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Thông tin giao nhận',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _InfoLine('Người mua', order.buyerName),
                    _InfoLine('SĐT nhận hàng', order.buyerPhone ?? '—'),
                    _InfoLine('Địa chỉ nhận', order.shippingAddress ?? '—'),
                    _InfoLine(
                      'Người bán',
                      '${order.sellerName}${order.sellerPhone != null ? ' (${order.sellerPhone})' : ''}',
                    ),
                    if (order.note != null && order.note!.isNotEmpty)
                      _InfoLine('Ghi chú', order.note!),
                    if (order.cancelReason != null &&
                        order.cancelReason!.isNotEmpty)
                      _InfoLine('Lý do hủy', order.cancelReason!),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tiến trình đơn hàng',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _InfoLine('Đặt mua lúc', formatDateTimeFull(order.createdAt)),
                    if (order.confirmedAt != null)
                      _InfoLine(
                        'Người bán xác nhận',
                        formatDateTimeFull(order.confirmedAt!),
                      ),
                    if (order.shippedAt != null)
                      _InfoLine(
                        'Bắt đầu giao hàng',
                        formatDateTimeFull(order.shippedAt!),
                      ),
                    if (order.completedAt != null)
                      _InfoLine(
                        'Hoàn tất nhận hàng',
                        formatDateTimeFull(order.completedAt!),
                      ),
                    if (order.cancelledAt != null)
                      _InfoLine(
                        'Thời điểm hủy',
                        formatDateTimeFull(order.cancelledAt!),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _InfoLine(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewOrderSheet extends StatefulWidget {
  final OrderModel order;

  const _ReviewOrderSheet({required this.order});

  @override
  State<_ReviewOrderSheet> createState() => _ReviewOrderSheetState();
}

class _ReviewOrderSheetState extends State<_ReviewOrderSheet> {
  int _rating = 5;
  final _commentCtrl = TextEditingController();
  bool _submitting = false;

  static const _quickTags = [
    'Đúng mô tả',
    'Đóng gói cẩn thận',
    'Giao hàng nhanh',
    'Người bán nhiệt tình',
  ];

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
    });
    try {
      await ReviewService.createReview(
        orderId: widget.order.orderId,
        rating: _rating,
        comment: _commentCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cảm ơn bạn đã gửi đánh giá!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Đánh giá người bán',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.order.itemName} · Người bán: ${widget.order.sellerName}',
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (int s = 1; s <= 5; s++)
                    IconButton(
                      onPressed: () => setState(() => _rating = s),
                      iconSize: 36,
                      icon: Icon(
                        s <= _rating
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: const Color(0xFFF59E0B),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tag in _quickTags)
                    ActionChip(
                      label: Text(tag, style: const TextStyle(fontSize: 12)),
                      onPressed: () {
                        final cur = _commentCtrl.text.trim();
                        _commentCtrl.text = cur.isEmpty ? tag : '$cur, $tag';
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _commentCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Nhận xét của bạn',
                  hintText: 'Chia sẻ trải nghiệm về chất lượng món đồ...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: Text(_submitting ? 'Đang gửi...' : 'Gửi đánh giá'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
