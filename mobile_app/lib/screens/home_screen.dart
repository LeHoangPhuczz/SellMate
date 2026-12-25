import 'package:flutter/material.dart';

import '../models/catalog_models.dart';
import '../services/auth_service.dart';
import '../services/catalog_service.dart';
import '../theme/app_theme.dart';
import 'create_item_screen.dart';
import 'item_detail_screen.dart';
import 'welcome_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  bool _isLoggedIn = false;
  String _userName = '';
  bool _loading = true;
  String? _error;

  List<CategoryModel> _categories = [];
  List<ItemModel> _items = [];

  int? _selectedParentId; // null = Tất cả
  String? _selectedProvince; // null = Toàn quốc
  String _selectedSort = 'newest'; // newest | priceAsc | priceDesc | deals
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_items.isEmpty) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final results = await Future.wait<dynamic>([
        AuthService.isLoggedIn(),
        AuthService.getSavedName(),
        CatalogService.getCategories(),
        CatalogService.getItems(),
      ]);

      if (!mounted) return;
      final loggedIn = results[0] as bool;
      final savedName = results[1] as String;
      final categories = results[2] as List<CategoryModel>;
      final items = results[3] as List<ItemModel>;

      setState(() {
        _isLoggedIn = loggedIn;
        _userName = savedName;
        _categories = categories;
        _items = items;
        _error = null;
        if (_selectedParentId != null &&
            !_parentCategories.any((c) => c.id == _selectedParentId)) {
          _selectedParentId = null;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  List<CategoryModel> get _parentCategories =>
      _categories.where((c) => c.parentId == null).toList();

  List<String> get _availableProvinces {
    final set = <String>{};
    for (final item in _items) {
      if (item.province != null && item.province!.trim().isNotEmpty) {
        set.add(item.province!.trim());
      }
    }
    final list = set.toList()..sort();
    return list;
  }

  bool _matchesParent(ItemModel item, int? parentId) {
    if (parentId == null) return true;
    if (item.categoryId == parentId) return true;
    return _categories.any(
      (c) => c.id == item.categoryId && c.parentId == parentId,
    );
  }

  List<ItemModel> get _filteredItems {
    final keyword = _query.trim().toLowerCase();
    final filtered = _items.where((item) {
      if (_selectedProvince != null && item.province != _selectedProvince) {
        return false;
      }
      if (!_matchesParent(item, _selectedParentId)) return false;
      if (_selectedSort == 'deals' && !item.hasDeal) return false;
      if (keyword.isNotEmpty) {
        final match =
            item.name.toLowerCase().contains(keyword) ||
            (item.brand ?? '').toLowerCase().contains(keyword) ||
            item.description.toLowerCase().contains(keyword) ||
            item.categoryName.toLowerCase().contains(keyword);
        if (!match) return false;
      }
      return true;
    }).toList();

    switch (_selectedSort) {
      case 'priceAsc':
        filtered.sort((a, b) => a.price.compareTo(b.price));
      case 'priceDesc':
        filtered.sort((a, b) => b.price.compareTo(a.price));
      case 'deals':
        filtered.sort((a, b) => b.discountPercent.compareTo(a.discountPercent));
      default:
        filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    return filtered;
  }

  int _countForParent(CategoryModel parent) {
    return _items.where((item) {
      if (_selectedProvince != null && item.province != _selectedProvince) {
        return false;
      }
      return _matchesParent(item, parent.id);
    }).length;
  }

  String? _thumbForParent(CategoryModel parent) {
    if (parent.imageUrl != null) return parent.imageUrl;
    for (final item in _items) {
      if (_matchesParent(item, parent.id) && item.imageUrl != null) {
        return item.imageUrl;
      }
    }
    return null;
  }

  String _selectedSectionTitle() {
    if (_selectedParentId == null) return 'Nổi bật hôm nay';
    for (final c in _parentCategories) {
      if (c.id == _selectedParentId) return c.name;
    }
    return 'Nổi bật hôm nay';
  }

  Future<void> _openProvincePicker() async {
    final provinces = _availableProvinces;
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Chọn khu vực giao dịch',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.public_rounded,
                  color: AppColors.primary,
                ),
                title: const Text('Toàn quốc'),
                trailing: _selectedProvince == null
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(ctx, '__ALL__'),
              ),
              for (final prov in provinces)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.location_on_outlined,
                    color: AppColors.muted,
                  ),
                  title: Text(prov),
                  trailing: _selectedProvince == prov
                      ? const Icon(
                          Icons.check_rounded,
                          color: AppColors.primary,
                        )
                      : null,
                  onTap: () => Navigator.pop(ctx, prov),
                ),
            ],
          ),
        ),
      ),
    );

    if (picked == null || !mounted) return;
    setState(() {
      _selectedProvince = picked == '__ALL__' ? null : picked;
    });
  }

  Future<void> _openItemDetail(ItemModel item) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ItemDetailScreen(item: item)),
    );
    if (changed == true && mounted) {
      await _load();
    }
  }

  Future<void> _openCreateItem() async {
    if (!_isLoggedIn) {
      await _openAuth();
      return;
    }
    if (_categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chưa tải được danh mục. Vui lòng thử lại.'),
        ),
      );
      return;
    }
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CreateItemScreen(categories: _categories),
      ),
    );
    if (created == true && mounted) {
      await _load();
    }
  }

  Future<void> _openAuth() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
    );
    if (mounted) {
      await _load();
    }
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredItems;

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateItem,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Đăng bán',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _load,
          child: ListView(
            controller: _scrollCtrl,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 12, bottom: 28),
            children: [
              // 1. Header khu vực giao dịch + nút tài khoản / đăng xuất
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: pagePadding),
                child: _buildHeader(),
              ),
              const SizedBox(height: 18),

              // 2. Tiêu đề 2 dòng + thanh tìm kiếm viên thuốc
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: pagePadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_isLoggedIn && _userName.isNotEmpty) ...[
                      Text(
                        'Xin chào, $_userName',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.link,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    const Text(
                      'Mua bán đồ gần bạn,\ngiao dịch thật an tâm.',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        height: 1.28,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: pagePadding),
                child: _buildSearchBar(),
              ),
              const SizedBox(height: 20),

              if (_loading && _items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 72),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (_error != null && _items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: pagePadding),
                  child: _buildErrorCard(_error!),
                )
              else ...[
                // 3. Khám phá danh mục (tab gạch chân + chip lọc nhanh)
                if (_parentCategories.isNotEmpty) ...[
                  const _SectionHeader(title: 'Khám phá danh mục', size: 17),
                  const SizedBox(height: 10),
                  _buildCategoryTabs(),
                  const SizedBox(height: 12),
                ],
                _buildSortChips(),
                const SizedBox(height: 20),

                // 4. Nổi bật hôm nay (lưới 2 cột thẻ sản phẩm)
                _SectionHeader(
                  title: _selectedSectionTitle(),
                  size: 18,
                  trailingText: '${filtered.length} món',
                ),
                const SizedBox(height: 12),
                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: pagePadding,
                    ),
                    child: _buildEmptyCard(),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: pagePadding,
                    ),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filtered.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.69,
                          ),
                      itemBuilder: (_, i) => _ProductCard(
                        item: filtered[i],
                        onTap: () => _openItemDetail(filtered[i]),
                      ),
                    ),
                  ),

                // 5. Xu hướng trên SellMate (thẻ pill ngang danh mục)
                if (_parentCategories.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  const _SectionHeader(
                    title: 'Xu hướng trên SellMate',
                    size: 18,
                  ),
                  const SizedBox(height: 12),
                  _buildTrendingCategories(),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: _availableProvinces.isEmpty ? null : _openProvincePicker,
            behavior: HitTestBehavior.opaque,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: AppColors.tint,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.location_on_outlined,
                    size: 19,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Khu vực giao dịch',
                        style: TextStyle(fontSize: 11, color: AppColors.muted),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              _selectedProvince ?? 'Toàn quốc',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 3),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: AppColors.muted,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_isLoggedIn)
          _CircleActionButton(
            icon: Icons.logout_rounded,
            tooltip: 'Đăng xuất',
            onTap: _logout,
          )
        else
          OutlinedButton(
            onPressed: _openAuth,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Đăng nhập'),
          ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (value) => setState(() => _query = value),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Tìm máy ảnh, laptop, lều trại...',
          hintStyle: const TextStyle(fontSize: 14, color: AppColors.hint),
          prefixIcon: const Icon(
            Icons.search_rounded,
            size: 20,
            color: AppColors.muted,
          ),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppColors.muted,
                  ),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() => _query = '');
                  },
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
        ),
      ),
    );
  }

  Widget _buildCategoryTabs() {
    final tabs = <(int?, String)>[
      (null, 'Tất cả'),
      for (final c in _parentCategories) (c.id, c.name),
    ];

    return Container(
      height: 38,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: pagePadding),
        itemCount: tabs.length,
        separatorBuilder: (_, _) => const SizedBox(width: 20),
        itemBuilder: (_, i) {
          final (id, label) = tabs[i];
          final active = _selectedParentId == id;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _selectedParentId = id),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                    color: active ? AppColors.link : AppColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  height: 2.5,
                  width: active ? 28 : 0,
                  decoration: BoxDecoration(
                    color: AppColors.link,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSortChips() {
    const options = <(String, String)>[
      ('newest', 'Mới nhất'),
      ('priceAsc', 'Giá thấp → cao'),
      ('priceDesc', 'Giá cao → thấp'),
      ('deals', 'Ưu đãi'),
    ];

    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: pagePadding),
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final (key, label) = options[i];
          final selected = _selectedSort == key;
          return GestureDetector(
            onTap: () => setState(() => _selectedSort = key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? Colors.white : AppColors.ink,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTrendingCategories() {
    final parents = _parentCategories;
    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: pagePadding),
        itemCount: parents.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final c = parents[i];
          final thumb = _thumbForParent(c);
          final count = _countForParent(c);
          return Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(44),
              side: const BorderSide(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                setState(() => _selectedParentId = c.id);
                _scrollCtrl.animateTo(
                  0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                );
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipOval(
                      child: SizedBox(
                        width: 58,
                        height: 58,
                        child: _NetworkOrFallbackImage(
                          imageUrl: thumb,
                          categoryName: c.name,
                          iconSize: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 150),
                          child: Text(
                            c.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$count món',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.muted,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildErrorCard(String message) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.wifi_off_rounded, size: 42, color: AppColors.muted),
          const SizedBox(height: 12),
          const Text(
            'Không thể tải dữ liệu',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _load, child: const Text('Thử lại')),
        ],
      ),
    );
  }

  Widget _buildEmptyCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 42,
            color: AppColors.muted,
          ),
          const SizedBox(height: 10),
          const Text(
            'Chưa tìm thấy đồ phù hợp',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Thử đổi từ khóa, danh mục hoặc chọn khu vực Toàn quốc.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          if (_selectedParentId != null ||
              _selectedProvince != null ||
              _query.isNotEmpty ||
              _selectedSort == 'deals') ...[
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: () {
                _searchCtrl.clear();
                setState(() {
                  _query = '';
                  _selectedParentId = null;
                  _selectedProvince = null;
                  _selectedSort = 'newest';
                });
              },
              child: const Text('Xóa bộ lọc'),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final double size;
  final String? trailingText;

  const _SectionHeader({
    required this.title,
    this.size = 18,
    this.trailingText,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: pagePadding),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: size,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          if (trailingText != null)
            Text(
              trailingText!,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.link,
              ),
            ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final ItemModel item;
  final VoidCallback onTap;

  const _ProductCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isNew = DateTime.now().difference(item.createdAt).inDays <= 7;
    final badgeText = item.isSold
        ? 'Đã bán'
        : item.hasDeal
        ? '-${item.discountPercent}%'
        : isNew
        ? 'Mới đăng'
        : conditionLabel(item.condition);

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1.04,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _NetworkOrFallbackImage(
                        imageUrl: item.imageUrl,
                        categoryName: item.categoryName,
                        iconSize: 36,
                      ),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            badgeText,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  item.locationText ?? item.categoryName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        formatVnd(item.price),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    if (item.isNegotiable) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.imageBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Thương lượng',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ],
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

class _CircleActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _CircleActionButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 20, color: AppColors.ink),
          ),
        ),
      ),
    );
  }
}

class _NetworkOrFallbackImage extends StatelessWidget {
  final String? imageUrl;
  final String categoryName;
  final double iconSize;

  const _NetworkOrFallbackImage({
    required this.imageUrl,
    required this.categoryName,
    required this.iconSize,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: AppColors.imageBg,
      child: Center(
        child: Icon(
          categoryIconFor(categoryName),
          size: iconSize,
          color: AppColors.primary,
        ),
      ),
    );

    if (imageUrl == null || imageUrl!.isEmpty) return fallback;

    return ColoredBox(
      color: AppColors.imageBg,
      child: Image.network(
        imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
          );
        },
      ),
    );
  }
}
