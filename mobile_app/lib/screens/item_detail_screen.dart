import 'package:flutter/material.dart';

import '../models/catalog_models.dart';
import '../services/auth_service.dart';
import '../services/catalog_service.dart';
import '../services/order_service.dart';
import '../theme/app_theme.dart';
import 'welcome_screen.dart';

class ItemDetailScreen extends StatefulWidget {
  final ItemModel item;

  const ItemDetailScreen({super.key, required this.item});

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  late ItemModel _item;
  bool _isLoggedIn = false;
  String? _currentUserId;
  bool _hasPurchased = false;
  int _currentImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _item = widget.item;
    _initData();
  }

  Future<void> _initData() async {
    final results = await Future.wait<dynamic>([
      AuthService.isLoggedIn(),
      AuthService.getUserId(),
    ]);
    if (!mounted) return;
    setState(() {
      _isLoggedIn = results[0] as bool;
      _currentUserId = results[1] as String?;
    });

    try {
      final fresh = await CatalogService.getItemById(_item.id);
      if (mounted) {
        setState(() => _item = fresh);
      }
    } catch (_) {
      // Giữ dữ liệu hiện có nếu không tải lại được
    }
  }

  List<String> get _imageUrls {
    final urls = _item.images
        .map((e) => e.imageUrl)
        .where((u) => u.isNotEmpty)
        .toList();
    if (urls.isEmpty && _item.imageUrl != null && _item.imageUrl!.isNotEmpty) {
      urls.add(_item.imageUrl!);
    }
    return urls;
  }

  bool get _isOwnItem =>
      _currentUserId != null && _currentUserId == _item.sellerId;

  bool get _canBuy => !_item.isSold && _item.quantity > 0 && !_isOwnItem;

  Future<void> _handleBuyTap() async {
    if (!_isLoggedIn) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      );
      await _initData();
      return;
    }

    if (!_canBuy) return;

    final purchased = await showModalBottomSheet<OrderModel>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PurchaseBottomSheet(item: _item),
    );

    if (purchased == null || !mounted) return;

    setState(() => _hasPurchased = true);
    await _initData();

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: AppColors.success),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Đặt mua thành công',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Đơn hàng #${purchased.orderId} đã được tạo.'),
            const SizedBox(height: 6),
            Text(
              'Sản phẩm: ${purchased.itemName}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text('Số lượng: ${purchased.quantity}'),
            const SizedBox(height: 4),
            Text(
              'Tổng tiền: ${formatVnd(purchased.totalPrice)}',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Người bán sẽ sớm liên hệ với bạn để xác nhận và giao hàng.',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final images = _imageUrls;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.pop(context, _hasPurchased);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text(
            'Chi tiết sản phẩm',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.pop(context, _hasPurchased),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(pagePadding, 8, pagePadding, 28),
          children: [
            // 1. Ảnh sản phẩm
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (images.isEmpty)
                      _FallbackImage(categoryName: _item.categoryName)
                    else
                      PageView.builder(
                        itemCount: images.length,
                        onPageChanged: (i) =>
                            setState(() => _currentImageIndex = i),
                        itemBuilder: (_, i) => Image.network(
                          images[i],
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              _FallbackImage(categoryName: _item.categoryName),
                        ),
                      ),
                    if (images.length > 1)
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${_currentImageIndex + 1}/${images.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 2. Thẻ thông tin chính
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _DetailPill(
                        text: _item.categoryName,
                        bg: AppColors.tint,
                        fg: AppColors.primary,
                      ),
                      _DetailPill(
                        text: conditionLabel(_item.condition),
                        bg: AppColors.imageBg,
                        fg: AppColors.ink,
                      ),
                      if (_item.hasDeal)
                        _DetailPill(
                          text: 'Giảm ${_item.discountPercent}%',
                          bg: AppColors.accentSoft,
                          fg: AppColors.primaryDark,
                        ),
                      if (_item.isSold || _item.quantity <= 0)
                        const _DetailPill(
                          text: 'Đã bán',
                          bg: AppColors.border,
                          fg: AppColors.muted,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _item.name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                      height: 1.3,
                    ),
                  ),
                  if (_item.brand != null && _item.brand!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Thương hiệu: ${_item.brand}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatVnd(_item.price),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      if (_item.originalPrice != null &&
                          _item.originalPrice! > _item.price) ...[
                        const SizedBox(width: 8),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(
                            formatVnd(_item.originalPrice!),
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.muted,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        _item.isNegotiable
                            ? Icons.handshake_outlined
                            : Icons.sell_outlined,
                        size: 16,
                        color: AppColors.link,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _item.isNegotiable
                            ? 'Có thể thương lượng giá'
                            : 'Giá cố định',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.link,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _item.quantity > 0
                            ? 'Còn ${_item.quantity} sản phẩm'
                            : 'Hết hàng',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                  if (_item.locationText != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _item.locationText!,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 3. Thông tin người bán
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.tint,
                    child: Text(
                      _item.sellerName.isNotEmpty
                          ? _item.sellerName[0].toUpperCase()
                          : 'U',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Người bán',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _item.sellerName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        if (_item.sellerPhone != null &&
                            _item.sellerPhone!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            _item.sellerPhone!,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 4. Mô tả & khuyết điểm
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Mô tả sản phẩm',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _item.description.isNotEmpty
                        ? _item.description
                        : 'Người bán chưa thêm mô tả chi tiết.',
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.55,
                      color: AppColors.ink,
                    ),
                  ),
                  if (_item.knownDefects != null &&
                      _item.knownDefects!.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Divider(),
                    const SizedBox(height: 12),
                    const Text(
                      'Tình trạng / khuyết điểm đã biết',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _item.knownDefects!,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Giá bán',
                      style: TextStyle(fontSize: 11.5, color: AppColors.muted),
                    ),
                    Text(
                      formatVnd(_item.price),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: (_item.isSold || _item.quantity <= 0 || _isOwnItem)
                        ? null
                        : _handleBuyTap,
                    icon: const Icon(Icons.shopping_bag_outlined, size: 19),
                    label: Text(
                      _isOwnItem
                          ? 'Sản phẩm của bạn'
                          : (_item.isSold || _item.quantity <= 0)
                          ? 'Đã bán'
                          : _isLoggedIn
                          ? 'Mua ngay'
                          : 'Đăng nhập để mua',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PurchaseBottomSheet extends StatefulWidget {
  final ItemModel item;

  const _PurchaseBottomSheet({required this.item});

  @override
  State<_PurchaseBottomSheet> createState() => _PurchaseBottomSheetState();
}

class _PurchaseBottomSheetState extends State<_PurchaseBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  int _quantity = 1;
  bool _submitting = false;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    try {
      final order = await OrderService.createOrder(
        itemId: widget.item.id,
        quantity: _quantity,
        shippingAddress: _addressCtrl.text,
        buyerPhone: _phoneCtrl.text,
        note: _noteCtrl.text,
      );
      if (!mounted) return;
      Navigator.pop(context, order);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.item.price * _quantity;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Xác nhận đặt mua',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, color: AppColors.muted),
                ),
                const SizedBox(height: 16),
                if (widget.item.quantity > 1) ...[
                  Row(
                    children: [
                      const Text(
                        'Số lượng',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: _quantity > 1
                            ? () => setState(() => _quantity--)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text(
                        '$_quantity',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        onPressed: _quantity < widget.item.quantity
                            ? () => setState(() => _quantity++)
                            : null,
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Số điện thoại nhận hàng *',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  validator: (v) {
                    final s = v?.trim() ?? '';
                    if (s.length < 9) {
                      return 'Vui lòng nhập số điện thoại hợp lệ';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _addressCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Địa chỉ giao / gặp nhận hàng *',
                    prefixIcon: const Icon(Icons.location_on_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Vui lòng nhập địa chỉ nhận hàng'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _noteCtrl,
                  decoration: InputDecoration(
                    labelText: 'Ghi chú cho người bán (tùy chọn)',
                    prefixIcon: const Icon(Icons.note_alt_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.tint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Text(
                        'Tổng thanh toán',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        formatVnd(total),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Xác nhận mua'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailPill extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;

  const _DetailPill({required this.text, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class _FallbackImage extends StatelessWidget {
  final String categoryName;

  const _FallbackImage({required this.categoryName});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.imageBg,
      child: Center(
        child: Icon(
          categoryIconFor(categoryName),
          size: 56,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
