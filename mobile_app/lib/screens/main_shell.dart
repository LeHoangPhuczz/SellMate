import 'package:flutter/material.dart';
import '../models/catalog_models.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import '../services/catalog_service.dart';
import '../services/favorite_service.dart';
import '../services/order_service.dart';
import '../theme/app_theme.dart';
import 'account_screen.dart';
import 'create_item_screen.dart';
import 'home_screen.dart';
import 'orders_screen.dart';
import 'saved_cart_screen.dart';
import 'welcome_screen.dart';

class MainShell extends StatefulWidget {
  final int initialIndex;

  const MainShell({super.key, this.initialIndex = 0});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _index;
  int _homeRefreshSeed = 0;
  int _ordersActionCount = 0;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _initGlobalState();
  }

  Future<void> _initGlobalState() async {
    await CartService.load();
    await FavoriteService.refreshIds();
    await _refreshOrderBadge();
  }

  Future<void> _refreshOrderBadge() async {
    final loggedIn = await AuthService.isLoggedIn();
    if (!loggedIn) {
      if (mounted) {
        setState(() {
          _ordersActionCount = 0;
        });
      }
      return;
    }

    try {
      final results = await Future.wait<List<OrderModel>>([
        OrderService.getMyPurchases(),
        OrderService.getMySales(),
      ]);
      if (!mounted) return;
      final buyAct = results[0]
          .where(
            (o) =>
                o.status == 'Shipping' ||
                (o.status == 'Completed' && !o.hasReviewed),
          )
          .length;
      final sellAct = results[1]
          .where((o) => o.status == 'Pending' || o.status == 'Confirmed')
          .length;
      setState(() {
        _ordersActionCount = buyAct + sellAct;
      });
    } catch (_) {}
  }

  Future<void> _openCreateListing() async {
    final loggedIn = await AuthService.isLoggedIn();
    if (!mounted) return;
    if (!loggedIn) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      );
      await _initGlobalState();
      return;
    }

    List<CategoryModel> categories = [];
    try {
      categories = await CatalogService.getCategories();
    } catch (_) {}

    if (!mounted) return;
    if (categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chưa tải được danh mục từ server. Vui lòng thử lại.'),
        ),
      );
      return;
    }

    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CreateItemScreen(categories: categories),
      ),
    );

    if (created == true && mounted) {
      setState(() {
        _homeRefreshSeed++;
        _index = 0;
      });
    }
  }

  void _selectTab(int next) {
    if (next == 2) {
      _openCreateListing();
      return;
    }
    setState(() {
      _index = next;
    });
    _refreshOrderBadge();
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (_index) {
      0 => HomeScreen(
        key: ValueKey('home_$_homeRefreshSeed'),
        onSwitchTab: _selectTab,
      ),
      1 => SavedCartScreen(
        onCheckoutSuccess: () {
          _refreshOrderBadge();
          setState(() {
            _homeRefreshSeed++;
            _index = 3;
          });
        },
      ),
      3 => OrdersScreen(onPendingChanged: _refreshOrderBadge),
      4 => AccountScreen(onSwitchTab: _selectTab),
      _ => HomeScreen(onSwitchTab: _selectTab),
    };

    return Scaffold(
      body: body,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                Expanded(
                  child: _BottomNavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: 'Trang chủ',
                    active: _index == 0,
                    onTap: () => _selectTab(0),
                  ),
                ),
                Expanded(
                  child: ValueListenableBuilder(
                    valueListenable: CartService.items,
                    builder: (_, _, _) => _BottomNavItem(
                      icon: Icons.shopping_cart_outlined,
                      activeIcon: Icons.shopping_cart_rounded,
                      label: 'Giỏ & Lưu',
                      badgeCount: CartService.totalCount,
                      active: _index == 1,
                      onTap: () => _selectTab(1),
                    ),
                  ),
                ),
                SizedBox(
                  width: 68,
                  child: Center(
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _openCreateListing,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.28),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _BottomNavItem(
                    icon: Icons.receipt_long_outlined,
                    activeIcon: Icons.receipt_long_rounded,
                    label: 'Đơn hàng',
                    badgeCount: _ordersActionCount,
                    active: _index == 3,
                    onTap: () => _selectTab(3),
                  ),
                ),
                Expanded(
                  child: _BottomNavItem(
                    icon: Icons.person_outline_rounded,
                    activeIcon: Icons.person_rounded,
                    label: 'Tài khoản',
                    active: _index == 4,
                    onTap: () => _selectTab(4),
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

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final int badgeCount;
  final VoidCallback onTap;

  const _BottomNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.primary : AppColors.muted;

    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(active ? activeIcon : icon, size: 23, color: color),
              if (badgeCount > 0)
                Positioned(
                  right: -8,
                  top: -5,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(minWidth: 16),
                    child: Text(
                      badgeCount > 99 ? '99+' : '$badgeCount',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
