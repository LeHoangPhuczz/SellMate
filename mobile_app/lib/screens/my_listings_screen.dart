import 'package:flutter/material.dart';
import '../models/catalog_models.dart';
import '../services/catalog_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_widgets.dart';
import 'create_item_screen.dart';
import 'item_detail_screen.dart';

class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({super.key});

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen> {
  bool _loading = true;
  List<CategoryModel> _categories = [];
  List<ItemModel> _items = [];
  String _tab = 'Available'; // Available | Sold | Hidden

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
    });
    try {
      final results = await Future.wait<dynamic>([
        CatalogService.getCategories(),
        CatalogService.getMyItems(),
      ]);
      if (!mounted) return;
      setState(() {
        _categories = results[0] as List<CategoryModel>;
        _items = results[1] as List<ItemModel>;
      });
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
          _loading = false;
        });
      }
    }
  }

  List<ItemModel> get _filtered => _items.where((i) {
    if (_tab == 'Available') return i.status == 'Available';
    if (_tab == 'Sold') return i.status == 'Sold';
    return i.status == 'Hidden';
  }).toList();

  Future<void> _editItem(ItemModel item) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CreateItemScreen(categories: _categories, editingItem: item),
      ),
    );
    if (changed == true) await _load();
  }

  Future<void> _toggleVisibility(ItemModel item) async {
    try {
      await CatalogService.toggleVisibility(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            item.status == 'Hidden'
                ? 'Đã mở bán lại sản phẩm.'
                : 'Đã tạm ẩn tin đăng.',
          ),
          backgroundColor: AppColors.success,
        ),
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

  Future<void> _deleteItem(ItemModel item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa tin đăng?'),
        content: Text('Bạn có chắc muốn xóa "${item.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await CatalogService.deleteItem(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã xóa tin đăng.'),
          backgroundColor: AppColors.success,
        ),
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

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    final availCount = _items.where((i) => i.status == 'Available').length;
    final soldCount = _items.where((i) => i.status == 'Sold').length;
    final hiddenCount = _items.where((i) => i.status == 'Hidden').length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Quản lý tin đăng',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Đăng bán mới',
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: _categories.isEmpty
                ? null
                : () async {
                    final created = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            CreateItemScreen(categories: _categories),
                      ),
                    );
                    if (created == true) await _load();
                  },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(pagePadding, 4, pagePadding, 10),
            child: Row(
              children: [
                for (final (key, label) in [
                  ('Available', 'Đang bán ($availCount)'),
                  ('Sold', 'Đã bán ($soldCount)'),
                  ('Hidden', 'Đang ẩn ($hiddenCount)'),
                ])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () => setState(() => _tab = key),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _tab == key
                                ? AppColors.primary
                                : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _tab == key
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                          ),
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: _tab == key ? Colors.white : AppColors.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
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
                            children: const [
                              SizedBox(height: 50),
                              EmptyStateCard(
                                icon: Icons.storefront_outlined,
                                title: 'Chưa có tin đăng nào ở mục này',
                                subtitle:
                                    'Bấm dấu + để đăng bán món đồ không còn dùng tới.',
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(pagePadding),
                            itemCount: list.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, i) {
                              final it = list[i];
                              return Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  children: [
                                    InkWell(
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              ItemDetailScreen(item: it),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            child: SizedBox(
                                              width: 68,
                                              height: 68,
                                              child: NetworkOrFallbackImage(
                                                imageUrl: it.imageUrl,
                                                categoryName: it.categoryName,
                                                iconSize: 26,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  it.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '${formatVnd(it.price)} · Còn ${it.quantity}',
                                                  style: const TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors.primary,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  'Đăng ngày ${formatDateShort(it.createdAt)}',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: AppColors.muted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    const Divider(),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        TextButton.icon(
                                          onPressed: () => _editItem(it),
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            size: 17,
                                          ),
                                          label: const Text('Sửa'),
                                        ),
                                        TextButton.icon(
                                          onPressed: () =>
                                              _toggleVisibility(it),
                                          icon: Icon(
                                            it.status == 'Hidden'
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                            size: 17,
                                          ),
                                          label: Text(
                                            it.status == 'Hidden'
                                                ? 'Mở bán'
                                                : 'Ẩn tin',
                                          ),
                                        ),
                                        TextButton.icon(
                                          style: TextButton.styleFrom(
                                            foregroundColor: AppColors.error,
                                          ),
                                          onPressed: () => _deleteItem(it),
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 17,
                                          ),
                                          label: const Text('Xóa'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}
