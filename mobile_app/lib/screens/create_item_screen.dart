import 'package:flutter/material.dart';

import '../models/catalog_models.dart';
import '../services/catalog_service.dart';
import '../theme/app_theme.dart';

class CreateItemScreen extends StatefulWidget {
  final List<CategoryModel> categories;

  const CreateItemScreen({super.key, required this.categories});

  @override
  State<CreateItemScreen> createState() => _CreateItemScreenState();
}

class _CreateItemScreenState extends State<CreateItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _originalPriceCtrl = TextEditingController();
  final _quantityCtrl = TextEditingController(text: '1');
  final _provinceCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _imageUrlCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _defectsCtrl = TextEditingController();

  int? _selectedCategoryId;
  int _condition = 2; // 1=New, 2=LikeNew, 3=Good, 4=Fair, 5=Damaged
  bool _isNegotiable = true;
  bool _submitting = false;

  static const _conditions = <(int, String)>[
    (1, 'Mới 100%'),
    (2, 'Như mới'),
    (3, 'Tốt'),
    (4, 'Khá'),
    (5, 'Hư hỏng nhẹ'),
  ];

  List<CategoryModel> get _selectableCategories {
    final children = widget.categories.where((c) => c.parentId != null).toList();
    return children.isNotEmpty ? children : widget.categories;
  }

  @override
  void initState() {
    super.initState();
    final cats = _selectableCategories;
    if (cats.isNotEmpty) {
      _selectedCategoryId = cats.first.id;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _brandCtrl.dispose();
    _priceCtrl.dispose();
    _originalPriceCtrl.dispose();
    _quantityCtrl.dispose();
    _provinceCtrl.dispose();
    _areaCtrl.dispose();
    _imageUrlCtrl.dispose();
    _descCtrl.dispose();
    _defectsCtrl.dispose();
    super.dispose();
  }

  num? _parseMoney(String text) {
    final cleaned = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.isEmpty) return null;
    return num.tryParse(cleaned);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng chọn danh mục sản phẩm.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final price = _parseMoney(_priceCtrl.text);
    if (price == null || price < 1000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Giá bán phải từ 1.000 đ trở lên.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final originalPrice = _parseMoney(_originalPriceCtrl.text);
    final quantity = int.tryParse(_quantityCtrl.text.trim()) ?? 1;

    setState(() => _submitting = true);
    try {
      await CatalogService.createItem(
        itemName: _nameCtrl.text,
        brand: _brandCtrl.text,
        description: _descCtrl.text,
        knownDefects: _defectsCtrl.text,
        price: price,
        originalPrice: originalPrice,
        isNegotiable: _isNegotiable,
        quantity: quantity < 1 ? 1 : quantity,
        condition: _condition,
        province: _provinceCtrl.text,
        area: _areaCtrl.text,
        categoryId: _selectedCategoryId!,
        imageUrl: _imageUrlCtrl.text,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đăng bán sản phẩm thành công!'),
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
      if (mounted) setState(() => _submitting = false);
    }
  }

  InputDecoration _inputDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cats = _selectableCategories;
    final previewUrl = _imageUrlCtrl.text.trim();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Đăng bán sản phẩm',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(pagePadding, 10, pagePadding, 32),
          children: [
            TextFormField(
              controller: _nameCtrl,
              decoration: _inputDecoration(
                'Tên sản phẩm *',
                hint: 'Vd: iPhone 14 Pro 128GB đẹp keng',
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Vui lòng nhập tên sản phẩm'
                  : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: _selectedCategoryId,
              decoration: _inputDecoration('Danh mục *'),
              items: [
                for (final c in cats)
                  DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (v) => setState(() => _selectedCategoryId = v),
              validator: (v) => v == null ? 'Vui lòng chọn danh mục' : null,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration(
                      'Giá bán (VNĐ) *',
                      hint: 'Vd: 2500000',
                    ),
                    validator: (v) {
                      final p = _parseMoney(v ?? '');
                      if (p == null || p < 1000) return 'Từ 1.000 đ';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _originalPriceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration(
                      'Giá gốc (tùy chọn)',
                      hint: 'Để hiện % giảm',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _condition,
                    decoration: _inputDecoration('Tình trạng'),
                    items: [
                      for (final (val, label) in _conditions)
                        DropdownMenuItem(value: val, child: Text(label)),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _condition = v);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 110,
                  child: TextFormField(
                    controller: _quantityCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration('Số lượng'),
                    validator: (v) {
                      final q = int.tryParse(v?.trim() ?? '');
                      if (q == null || q < 1) return '>= 1';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: SwitchListTile(
                title: const Text(
                  'Cho phép thương lượng giá',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500),
                ),
                activeThumbColor: AppColors.primary,
                value: _isNegotiable,
                onChanged: (v) => setState(() => _isNegotiable = v),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _brandCtrl,
              decoration: _inputDecoration(
                'Thương hiệu (tùy chọn)',
                hint: 'Vd: Sony, Apple, Nike...',
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _provinceCtrl,
                    decoration: _inputDecoration(
                      'Tỉnh / Thành phố',
                      hint: 'Vd: TP. Hồ Chí Minh',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _areaCtrl,
                    decoration: _inputDecoration(
                      'Quận / Huyện',
                      hint: 'Vd: Quận 1',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _imageUrlCtrl,
              onChanged: (_) => setState(() {}),
              decoration: _inputDecoration(
                'Link ảnh sản phẩm (URL, tùy chọn)',
                hint: 'https://...',
              ),
            ),
            if (previewUrl.startsWith('http://') ||
                previewUrl.startsWith('https://')) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    previewUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: AppColors.imageBg,
                      alignment: Alignment.center,
                      child: const Text(
                        'Không tải được ảnh xem trước',
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextFormField(
              controller: _descCtrl,
              maxLines: 4,
              decoration: _inputDecoration(
                'Mô tả chi tiết',
                hint: 'Tình trạng sử dụng, phụ kiện đi kèm, bảo hành...',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _defectsCtrl,
              maxLines: 2,
              decoration: _inputDecoration(
                'Khuyết điểm / lỗi (nếu có)',
                hint: 'Vd: Trầy nhẹ góc viền, không ảnh hưởng sử dụng',
              ),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.publish_rounded),
              label: Text(_submitting ? 'Đang đăng...' : 'Đăng bán ngay'),
            ),
          ],
        ),
      ),
    );
  }
}
