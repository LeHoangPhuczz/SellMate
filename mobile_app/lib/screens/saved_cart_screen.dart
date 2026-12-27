import 'package:flutter/material.dart';
import '../models/catalog_models.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import '../services/catalog_service.dart';
import '../services/favorite_service.dart';
import '../services/order_service.dart';
import '../services/wallet_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_widgets.dart';
import 'item_detail_screen.dart';
import 'welcome_screen.dart';

class SavedCartScreen extends StatefulWidget {
  final int initialTab;
  final VoidCallback? onCheckoutSuccess;

  const SavedCartScreen({
    super.key,
    this.initialTab = 0,
    this.onCheckoutSuccess,
  });

  @override
  State<SavedCartScreen> createState() => _SavedCartScreenState();
}

class _SavedCartScreenState extends State<SavedCartScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  bool _isLoggedIn = false;
  bool _loadingFav = true;
  List<ItemModel> _favorites = [];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab,
    );
    _loadFavorites();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    setState(() {
      _loadingFav = true;
    });
    final loggedIn = await AuthService.isLoggedIn();
    List<ItemModel> favs = [];
    if (loggedIn) {
      try {
        favs = await FavoriteService.getFavorites();
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _isLoggedIn = loggedIn;
      _favorites = favs;
      _loadingFav = false;
    });
  }

  Future<void> _openCheckoutSheet() async {
    final loggedIn = await AuthService.isLoggedIn();
    if (!mounted) return;
    if (!loggedIn) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      );
      await _loadFavorites();
      return;
    }

    final items = CartService.items.value;
    if (items.isEmpty) return;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CartCheckoutSheet(items: items),
    );

    if (ok == true && mounted) {
      await CartService.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đặt hàng thành công! Kiểm tra tại mục Đơn hàng.'),
          backgroundColor: AppColors.success,
        ),
      );
      widget.onCheckoutSuccess?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Giỏ hàng & Đã lưu',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.muted,
          indicatorColor: AppColors.primary,
          labelStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          tabs: [
            ValueListenableBuilder<List<CartItemModel>>(
              valueListenable: CartService.items,
              builder: (_, list, _) => Tab(
                text: list.isEmpty
                    ? 'Giỏ hàng'
                    : 'Giỏ hàng (${CartService.totalCount})',
              ),
            ),
            Tab(
              text: _favorites.isEmpty
                  ? 'Yêu thích'
                  : 'Yêu thích (${_favorites.length})',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [_buildCartTab(), _buildFavoritesTab()],
      ),
    );
  }

  Widget _buildCartTab() {
    return ValueListenableBuilder<List<CartItemModel>>(
      valueListenable: CartService.items,
      builder: (context, cartItems, _) {
        if (cartItems.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(pagePadding),
              child: EmptyStateCard(
                icon: Icons.shopping_cart_outlined,
                title: 'Giỏ hàng đang trống',
                subtitle:
                    'Hãy chọn thêm sản phẩm ưng ý trên Trang chủ để đặt mua nhanh.',
              ),
            ),
          );
        }

        final total = CartService.totalPrice;

        return Column(
          children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(pagePadding),
                itemCount: cartItems.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final c = cartItems[i];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 72,
                            height: 72,
                            child: NetworkOrFallbackImage(
                              imageUrl: c.imageUrl,
                              iconSize: 26,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.itemName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Người bán: ${c.sellerName}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                formatVnd(c.price),
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: AppColors.muted,
                              ),
                              onPressed: () =>
                                  CartService.removeItem(c.itemId),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _QtyBtn(
                                  icon: Icons.remove_rounded,
                                  onTap: () => CartService.updateQuantity(
                                    c.itemId,
                                    c.quantity - 1,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  child: Text(
                                    '${c.quantity}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                _QtyBtn(
                                  icon: Icons.add_rounded,
                                  onTap: c.quantity < c.maxQuantity
                                      ? () => CartService.updateQuantity(
                                          c.itemId,
                                          c.quantity + 1,
                                        )
                                      : null,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Tổng cộng (${CartService.totalCount} sản phẩm)',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatVnd(total),
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _openCheckoutSheet,
                    icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                    label: const Text('Đặt mua'),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFavoritesTab() {
    if (!_isLoggedIn) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(pagePadding),
          child: EmptyStateCard(
            icon: Icons.favorite_border_rounded,
            title: 'Đăng nhập để lưu sản phẩm',
            subtitle:
                'Lưu lại những món đồ yêu thích để theo dõi giá và mua nhanh bất cứ lúc nào.',
            actionLabel: 'Đăng nhập ngay',
            onAction: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WelcomeScreen()),
              );
              await _loadFavorites();
            },
          ),
        ),
      );
    }

    if (_loadingFav) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadFavorites,
      child: _favorites.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(pagePadding),
              children: const [
                SizedBox(height: 60),
                EmptyStateCard(
                  icon: Icons.favorite_border_rounded,
                  title: 'Chưa có sản phẩm yêu thích',
                  subtitle:
                      'Bấm biểu tượng trái tim trên thẻ sản phẩm để lưu vào danh sách này.',
                ),
              ],
            )
          : GridView.builder(
              padding: const EdgeInsets.all(pagePadding),
              itemCount: _favorites.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.69,
              ),
              itemBuilder: (_, i) {
                final item = _favorites[i];
                return ProductGridCard(
                  item: item,
                  isFavorite: true,
                  onFavoriteTap: () async {
                    await FavoriteService.toggleFavorite(item.id);
                    await _loadFavorites();
                  },
                  onTap: () async {
                    ItemModel target = item;
                    try {
                      target = await CatalogService.getItemById(item.id);
                    } catch (_) {}
                    if (!mounted) return;
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ItemDetailScreen(item: target),
                      ),
                    );
                    await _loadFavorites();
                  },
                );
              },
            ),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _QtyBtn({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: onTap == null ? AppColors.imageBg : AppColors.tint,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 16,
          color: onTap == null ? AppColors.hint : AppColors.primary,
        ),
      ),
    );
  }
}

class _CartCheckoutSheet extends StatefulWidget {
  final List<CartItemModel> items;

  const _CartCheckoutSheet({required this.items});

  @override
  State<_CartCheckoutSheet> createState() => _CartCheckoutSheetState();
}

class _CartCheckoutSheetState extends State<_CartCheckoutSheet> {
  final _formKey = GlobalKey<FormState>();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  int _paymentMethod = 1; // 1 = COD, 2 = Wallet
  num _walletBalance = 0;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _prefillUserInfo();
  }

  Future<void> _prefillUserInfo() async {
    try {
      final results = await Future.wait<dynamic>([
        AuthService.getProfile(),
        WalletService.getOverview(),
      ]);
      if (!mounted) return;
      final p = results[0] as UserProfileModel;
      final w = results[1] as WalletOverviewModel;
      setState(() {
        if (p.phoneNumber != null && p.phoneNumber!.isNotEmpty) {
          _phoneCtrl.text = p.phoneNumber!;
        }
        if (p.address != null && p.address!.isNotEmpty) {
          _addressCtrl.text = p.address!;
        }
        _walletBalance = w.balance;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
    });
    try {
      await OrderService.checkoutCart(
        items: widget.items
            .map((e) => {'itemId': e.itemId, 'quantity': e.quantity})
            .toList(),
        shippingAddress: _addressCtrl.text,
        buyerPhone: _phoneCtrl.text,
        note: _noteCtrl.text,
        paymentMethod: _paymentMethod,
      );
      if (!mounted) return;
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
    final total = widget.items.fold<num>(
      0,
      (sum, e) => sum + e.price * e.quantity,
    );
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
                  'Thanh toán giỏ hàng',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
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
                  validator: (v) => (v == null || v.trim().length < 9)
                      ? 'Vui lòng nhập SĐT hợp lệ'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _addressCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Địa chỉ nhận hàng *',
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
                    labelText: 'Ghi chú (tùy chọn)',
                    prefixIcon: const Icon(Icons.note_alt_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Phương thức thanh toán',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                _PaymentOptionTile(
                  title: 'Thanh toán khi nhận hàng (COD)',
                  subtitle: 'Kiểm tra hàng rồi thanh toán trực tiếp',
                  icon: Icons.payments_outlined,
                  selected: _paymentMethod == 1,
                  onTap: () => setState(() => _paymentMethod = 1),
                ),
                const SizedBox(height: 8),
                _PaymentOptionTile(
                  title: 'Ví SellMate',
                  subtitle: 'Số dư khả dụng: ${formatVnd(_walletBalance)}',
                  icon: Icons.account_balance_wallet_outlined,
                  selected: _paymentMethod == 2,
                  onTap: () => setState(() => _paymentMethod = 2),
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
                        style: TextStyle(fontWeight: FontWeight.w700),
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
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  child: Text(
                    _submitting ? 'Đang đặt hàng...' : 'Xác nhận đặt mua',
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

class _PaymentOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentOptionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.tint : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? AppColors.primary : AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}
