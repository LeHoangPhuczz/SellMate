import 'package:flutter/material.dart';
import '../models/catalog_models.dart';
import '../services/catalog_service.dart';
import '../services/review_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_widgets.dart';
import 'item_detail_screen.dart';

class SellerProfileSheet extends StatefulWidget {
  final String sellerId;
  final String initialSellerName;
  final int? currentItemId;

  const SellerProfileSheet({
    super.key,
    required this.sellerId,
    required this.initialSellerName,
    this.currentItemId,
  });

  @override
  State<SellerProfileSheet> createState() => _SellerProfileSheetState();
}

class _SellerProfileSheetState extends State<SellerProfileSheet> {
  bool _loading = true;
  String? _error;
  SellerProfileModel? _profile;
  List<ItemModel> _sellerItems = [];
  String _filter = 'all'; // all | pos | neu | neg

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        ReviewService.getSellerProfile(widget.sellerId),
        CatalogService.getItems(sellerId: widget.sellerId),
      ]);
      if (!mounted) return;
      setState(() {
        _profile = results[0] as SellerProfileModel;
        _sellerItems = (results[1] as List<ItemModel>)
            .where((e) => !e.isSold)
            .toList();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  List<ReviewModel> get _filteredReviews {
    final all = _profile?.reviews ?? [];
    return switch (_filter) {
      'pos' => all.where((r) => r.rating >= 4).toList(),
      'neu' => all.where((r) => r.rating == 3).toList(),
      'neg' => all.where((r) => r.rating <= 2).toList(),
      _ => all,
    };
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.of(context).size.height * 0.86;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: SafeArea(
        child: _loading
            ? const SizedBox(
                height: 280,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            : _error != null || _profile == null
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error ?? 'Không tải được hồ sơ người bán.'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _load,
                      child: const Text('Thử lại'),
                    ),
                  ],
                ),
              )
            : _buildContent(_profile!),
      ),
    );
  }

  Widget _buildContent(SellerProfileModel p) {
    final reviews = _filteredReviews;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      shrinkWrap: true,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Hồ sơ người bán',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Thẻ thông tin người bán & giới thiệu shop
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.primary,
                    child: Text(
                      p.fullName.isNotEmpty ? p.fullName[0].toUpperCase() : 'S',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                p.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.verified_rounded,
                              size: 17,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Tham gia từ ${formatDateShort(p.joinedAt)}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.muted,
                          ),
                        ),
                        if (p.phoneNumber != null &&
                            p.phoneNumber!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            'SĐT liên hệ: ${p.phoneNumber}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.link,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.storefront_outlined,
                          size: 15,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Giới thiệu gian hàng',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (p.bio != null && p.bio!.trim().isNotEmpty)
                          ? p.bio!
                          : 'Người bán chưa cập nhật lời giới thiệu gian hàng.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: (p.bio != null && p.bio!.trim().isNotEmpty)
                            ? AppColors.ink
                            : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 3 ô thống kê nhanh
        Row(
          children: [
            Expanded(
              child: _StatBox(
                value: p.totalReviews == 0 ? 'Mới' : '${p.positivePercent}%',
                label: 'Tích cực',
                sub: p.totalReviews == 0
                    ? 'Chưa có đánh giá'
                    : '★ ${p.averageRating.toStringAsFixed(1)} (${p.totalReviews})',
                highlight: p.totalReviews > 0,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatBox(
                value: '${p.activeItemsCount}',
                label: 'Sản phẩm',
                sub: 'Đang mở bán',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatBox(
                value: '${p.soldOrdersCount}',
                label: 'Đơn bán',
                sub: 'Đã hoàn tất',
              ),
            ),
          ],
        ),

        // Sản phẩm khác của người bán
        if (_sellerItems.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            'Sản phẩm đang bán (${_sellerItems.length})',
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 170,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _sellerItems.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final it = _sellerItems[i];
                final isCurrent = it.id == widget.currentItemId;
                return SizedBox(
                  width: 138,
                  child: Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: isCurrent ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: isCurrent
                          ? null
                          : () {
                              Navigator.pop(context);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ItemDetailScreen(item: it),
                                ),
                              );
                            },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: SizedBox(
                              width: double.infinity,
                              child: NetworkOrFallbackImage(
                                imageUrl: it.imageUrl,
                                categoryName: it.categoryName,
                                iconSize: 28,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  it.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatVnd(it.price),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],

        const SizedBox(height: 18),
        const Text(
          'Đánh giá từ người mua',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _FilterPill(
              label: 'Tất cả (${p.totalReviews})',
              selected: _filter == 'all',
              onTap: () => setState(() => _filter = 'all'),
            ),
            _FilterPill(
              label: 'Tích cực (${p.positiveCount})',
              selected: _filter == 'pos',
              onTap: () => setState(() => _filter = 'pos'),
            ),
            _FilterPill(
              label: 'Trung lập (${p.neutralCount})',
              selected: _filter == 'neu',
              onTap: () => setState(() => _filter = 'neu'),
            ),
            _FilterPill(
              label: 'Tiêu cực (${p.negativeCount})',
              selected: _filter == 'neg',
              onTap: () => setState(() => _filter = 'neg'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (reviews.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'Chưa có đánh giá nào trong mục này.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          )
        else
          for (final r in reviews)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: AppColors.tint,
                        child: Text(
                          r.reviewerName.isNotEmpty
                              ? r.reviewerName[0].toUpperCase()
                              : 'K',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          r.reviewerName,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        formatDateShort(r.createdAt),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      for (int s = 1; s <= 5; s++)
                        Icon(
                          s <= r.rating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: 16,
                          color: const Color(0xFFF59E0B),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.imageBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Sản phẩm mua: ${r.itemName}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                  if (r.comment != null && r.comment!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      r.comment!,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.ink,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  final String value;
  final String label;
  final String sub;
  final bool highlight;

  const _StatBox({
    required this.value,
    required this.label,
    required this.sub,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: highlight ? AppColors.success : AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.ink,
          ),
        ),
      ),
    );
  }
}
