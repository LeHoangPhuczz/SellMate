import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/catalog_models.dart';
import '../services/catalog_service.dart';
import '../theme/app_theme.dart';

class CreateItemScreen extends StatefulWidget {
  final List<CategoryModel> categories;
  final ItemModel? editingItem;

  const CreateItemScreen({
    super.key,
    required this.categories,
    this.editingItem,
  });

  @override
  State<CreateItemScreen> createState() => _CreateItemScreenState();
}

class _CreateItemScreenState extends State<CreateItemScreen> {
  static const int _maxImages = 10;

  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  final _nameCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _originalPriceCtrl = TextEditingController();
  final _quantityCtrl = TextEditingController(text: '1');
  final _provinceCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _defectsCtrl = TextEditingController();

  final List<String> _existingImageUrls = [];
  final List<XFile> _selectedImages = [];

  int? _selectedCategoryId;
  int _condition = 2; // 1=New, 2=LikeNew, 3=Good, 4=Fair, 5=Damaged
  bool _isNegotiable = true;
  bool _submitting = false;

  bool get _isEdit => widget.editingItem != null;

  static const _conditions = <(int, String)>[
    (1, 'Mới 100%'),
    (2, 'Như mới'),
    (3, 'Tốt'),
    (4, 'Khá'),
    (5, 'Hư hỏng nhẹ'),
  ];

  List<CategoryModel> get _selectableCategories {
    final children =
        widget.categories.where((c) => c.parentId != null).toList();
    return children.isNotEmpty ? children : widget.categories;
  }

  int _conditionFromName(String cond) => switch (cond) {
    'New' => 1,
    'LikeNew' => 2,
    'Good' => 3,
    'Fair' => 4,
    'Damaged' => 5,
    _ => 2,
  };

  @override
  void initState() {
    super.initState();
    final cats = _selectableCategories;
    final edit = widget.editingItem;
    if (edit != null) {
      _nameCtrl.text = edit.name;
      _brandCtrl.text = edit.brand ?? '';
      _priceCtrl.text = edit.price.round().toString();
      if (edit.originalPrice != null) {
        _originalPriceCtrl.text = edit.originalPrice!.round().toString();
      }
      _quantityCtrl.text =
          (edit.quantity > 0 ? edit.quantity : 1).toString();
      _provinceCtrl.text = edit.province ?? '';
      _areaCtrl.text = edit.area ?? '';
      _descCtrl.text = edit.description;
      _defectsCtrl.text = edit.knownDefects ?? '';
      _isNegotiable = edit.isNegotiable;
      _condition = _conditionFromName(edit.condition);
      _selectedCategoryId = cats.any((c) => c.id == edit.categoryId)
          ? edit.categoryId
          : (cats.isNotEmpty ? cats.first.id : edit.categoryId);
      for (final img in edit.images) {
        if (img.imageUrl.isNotEmpty) _existingImageUrls.add(img.imageUrl);
      }
      if (_existingImageUrls.isEmpty &&
          edit.imageUrl != null &&
          edit.imageUrl!.isNotEmpty) {
        _existingImageUrls.add(edit.imageUrl!);
      }
    } else if (cats.isNotEmpty) {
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
    _descCtrl.dispose();
    _defectsCtrl.dispose();
    super.dispose();
  }

  int get _totalImages => _existingImageUrls.length + _selectedImages.length;

  num? _parseMoney(String text) {
    final cleaned = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.isEmpty) return null;
    return num.tryParse(cleaned);
  }

  Future<void> _showImageSourceSheet() async {
    final remaining = _maxImages - _totalImages;
    if (remaining <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bạn chỉ có thể chọn tối đa $_maxImages ảnh.'),
        ),
      );
      return;
    }

    final source = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Thêm ảnh sản phẩm (còn tối đa $remaining ảnh)',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: AppColors.tint,
                  child: Icon(
                    Icons.photo_library_outlined,
                    color: AppColors.primary,
                  ),
                ),
                title: const Text('Chọn từ thư viện ảnh'),
                subtitle: const Text('Có thể chọn nhiều ảnh cùng lúc'),
                onTap: () => Navigator.pop(ctx, 'gallery'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: AppColors.tint,
                  child: Icon(
                    Icons.photo_camera_outlined,
                    color: AppColors.primary,
                  ),
                ),
                title: const Text('Chụp ảnh mới'),
                subtitle: const Text('Mở camera chụp trực tiếp'),
                onTap: () => Navigator.pop(ctx, 'camera'),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null || !mounted) return;

    try {
      if (source == 'camera') {
        final photo = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 85,
          maxWidth: 1600,
        );
        if (photo != null && mounted) {
          setState(() => _selectedImages.add(photo));
        }
      } else {
        if (remaining == 1) {
          final photo = await _picker.pickImage(
            source: ImageSource.gallery,
            imageQuality: 85,
            maxWidth: 1600,
          );
          if (photo != null && mounted) {
            setState(() => _selectedImages.add(photo));
          }
        } else {
          final picked = await _picker.pickMultiImage(
            limit: remaining,
            imageQuality: 85,
            maxWidth: 1600,
          );
          if (picked.isNotEmpty && mounted) {
            final toAdd = picked.take(remaining).toList();
            setState(() => _selectedImages.addAll(toAdd));
          }
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Không thể chọn ảnh: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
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

    setState(() {
      _submitting = true;
    });
    try {
      List<String> newlyUploaded = [];
      if (_selectedImages.isNotEmpty) {
        newlyUploaded = await CatalogService.uploadImages(
          _selectedImages.map((e) => e.path).toList(),
        );
      }

      final allImageUrls = [..._existingImageUrls, ...newlyUploaded];

      if (_isEdit) {
        await CatalogService.updateItem(
          itemId: widget.editingItem!.id,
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
          imageUrls: allImageUrls,
        );
      } else {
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
          imageUrls: allImageUrls,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Đã cập nhật tin đăng thành công!'
                : 'Đăng bán sản phẩm thành công!',
          ),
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

  Widget _buildImagePickerSection() {
    final canAddMore = _totalImages < _maxImages;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Hình ảnh sản phẩm',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              Text(
                '$_totalImages/$_maxImages ảnh',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.link,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Ảnh đầu tiên sẽ được dùng làm ảnh bìa hiển thị.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          if (_totalImages == 0)
            InkWell(
              onTap: _submitting ? null : _showImageSourceSheet,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 120,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_photo_alternate_outlined,
                      size: 36,
                      color: AppColors.primary,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Tải ảnh từ máy lên',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Tối đa $_maxImages ảnh (JPG, PNG, WEBP)',
                      style: TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            )
          else
            SizedBox(
              height: 104,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _totalImages + (canAddMore ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  if (canAddMore && i == _totalImages) {
                    return InkWell(
                      onTap: _submitting ? null : _showImageSourceSheet,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.4),
                          ),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo_outlined,
                              size: 26,
                              color: AppColors.primary,
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Thêm ảnh',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final isExisting = i < _existingImageUrls.length;
                  final Widget preview = isExisting
                      ? Image.network(
                          _existingImageUrls[i],
                          width: 104,
                          height: 104,
                          fit: BoxFit.cover,
                        )
                      : Image.file(
                          File(
                            _selectedImages[i - _existingImageUrls.length].path,
                          ),
                          width: 104,
                          height: 104,
                          fit: BoxFit.cover,
                        );

                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: preview,
                      ),
                      if (i == 0)
                        Positioned(
                          left: 6,
                          bottom: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Ảnh bìa',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: _submitting
                              ? null
                              : () {
                                  setState(() {
                                    if (isExisting) {
                                      _existingImageUrls.removeAt(i);
                                    } else {
                                      _selectedImages.removeAt(
                                        i - _existingImageUrls.length,
                                      );
                                    }
                                  });
                                },
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cats = _selectableCategories;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isEdit ? 'Chỉnh sửa tin đăng' : 'Đăng bán sản phẩm',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(pagePadding, 10, pagePadding, 32),
          children: [
            _buildImagePickerSection(),
            const SizedBox(height: 14),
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
                  : Icon(_isEdit ? Icons.save_outlined : Icons.publish_rounded),
              label: Text(
                _submitting
                    ? 'Đang lưu...'
                    : (_isEdit ? 'Lưu cập nhật' : 'Đăng bán ngay'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
