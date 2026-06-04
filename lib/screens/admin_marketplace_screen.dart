import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/cloudinary_service.dart';
import '../services/marketplace_service.dart';
import '../services/auth_service.dart';
import '../models/user.dart';

class AdminMarketplaceScreen extends StatefulWidget {
  const AdminMarketplaceScreen({super.key});

  @override
  State<AdminMarketplaceScreen> createState() =>
      _AdminMarketplaceScreenState();
}

class _AdminMarketplaceScreenState extends State<AdminMarketplaceScreen> {
  final MarketplaceService _service = MarketplaceService();
  final ImagePicker _picker = ImagePicker();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;
    final isAdmin = user?.role == UserRole.admin;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
        title: const Text('Kelola Marketplace',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              tooltip: 'Tambah Produk',
              onPressed: () => _showProductForm(context, user!),
            ),
        ],
      ),
      body: StreamBuilder<List<MarketplaceProduct>>(
        stream: _service.getProducts(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: Color(0xFF2E7D32)));
          }
          final products = snap.data ?? [];
          if (products.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.storefront_outlined,
                      size: 72, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text('Belum ada produk',
                      style: TextStyle(fontSize: 16, color: Colors.grey[500])),
                  if (isAdmin) ...[
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => _showProductForm(context, user!),
                      icon: const Icon(Icons.add),
                      label: const Text('Tambah Produk Pertama'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ]
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: products.length,
            itemBuilder: (context, i) {
              final p = products[i];
              return _AdminProductCard(
                product: p,
                isAdmin: isAdmin,
                onEdit: () => _showProductForm(context, user!, product: p),
                onDelete: () => _confirmDelete(context, p),
              );
            },
          );
        },
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _showProductForm(context, user!),
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Tambah Produk'),
            )
          : null,
    );
  }

  // ── Form Tambah / Edit Produk ───────────────────────────────
  void _showProductForm(BuildContext context, AppUser user,
      {MarketplaceProduct? product}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProductFormSheet(
        service: _service,
        user: user,
        product: product,
      ),
    );
  }

  // ── Konfirmasi hapus ────────────────────────────────────────
  void _confirmDelete(BuildContext context, MarketplaceProduct product) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Produk'),
        content: Text('Hapus "${product.name}"? Tindakan ini tidak bisa dibatalkan.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final ok = await _service.deleteProduct(product.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(ok ? 'Produk dihapus' : 'Gagal menghapus'),
                  backgroundColor: ok ? Colors.green : Colors.red,
                  behavior: SnackBarBehavior.floating,
                ));
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }
}

// ── Card produk di halaman admin ────────────────────────────────────────────
class _AdminProductCard extends StatelessWidget {
  final MarketplaceProduct product;
  final bool isAdmin;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AdminProductCard({
    required this.product,
    required this.isAdmin,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gambar produk
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: product.imageUrl.isNotEmpty
                  ? Image.network(
                      product.imageUrl,
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _imagePlaceholder(),
                    )
                  : _imagePlaceholder(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          product.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15),
                          maxLines: 2,
                        ),
                      ),
                      if (isAdmin) ...[
                        IconButton(
                          icon: const Icon(Icons.edit_outlined,
                              color: Color(0xFF2E7D32), size: 20),
                          onPressed: onEdit,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red, size: 20),
                          onPressed: onDelete,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      product.category,
                      style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF2E7D32),
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.description,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        'Rp ${_formatPrice(product.price)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Color(0xFF2E7D32)),
                      ),
                      const Spacer(),
                      if (product.productLink.isNotEmpty)
                        GestureDetector(
                          onTap: () =>
                              launchUrl(Uri.parse(product.productLink)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.orange,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text('Beli',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder() => Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.image_outlined, color: Colors.grey, size: 32),
      );

  String _formatPrice(double price) {
    if (price == 0) return 'Gratis';
    return price
        .toStringAsFixed(0)
        .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.');
  }
}

// ── Bottom sheet form produk ─────────────────────────────────────────────────
class _ProductFormSheet extends StatefulWidget {
  final MarketplaceService service;
  final AppUser user;
  final MarketplaceProduct? product;

  const _ProductFormSheet({
    required this.service,
    required this.user,
    this.product,
  });

  @override
  State<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<_ProductFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _linkCtrl;
  String _selectedCategory = 'Tanaman';
  File? _imageFile;
  String _existingImageUrl = '';
  bool _isUploading = false;
  bool _isSaving = false;

  static const List<String> _categories = [
    'Tanaman',
    'Pupuk',
    'Alat Kebun',
    'Benih/Bibit',
    'Media Tanam',
    'Pestisida',
    'Pot & Wadah',
    'Umum',
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _descCtrl = TextEditingController(text: p?.description ?? '');
    _priceCtrl = TextEditingController(
        text: p != null && p.price > 0 ? p.price.toStringAsFixed(0) : '');
    _linkCtrl = TextEditingController(text: p?.productLink ?? '');
    _selectedCategory = p?.category ?? 'Tanaman';
    _existingImageUrl = p?.imageUrl ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _linkCtrl.dispose();
    super.dispose();
  }

  // ── Pilih gambar dari galeri ────────────────────────────────
  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() => _imageFile = File(picked.path));
    }
  }

  // ── Upload ke Cloudinary lalu simpan ke Firestore ───────────
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_imageFile == null && _existingImageUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Pilih gambar produk terlebih dahulu'),
        backgroundColor: Colors.orange,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }

    setState(() => _isSaving = true);

    String imageUrl = _existingImageUrl;

    // Upload gambar baru ke Cloudinary jika ada
    if (_imageFile != null) {
      setState(() => _isUploading = true);
      final uploaded = await CloudinaryService.uploadImage(_imageFile!);
      setState(() => _isUploading = false);
      if (uploaded == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Gagal upload gambar ke Cloudinary'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ));
        }
        setState(() => _isSaving = false);
        return;
      }
      imageUrl = uploaded;
    }

    final price = double.tryParse(_priceCtrl.text.replaceAll('.', '')) ?? 0;

    bool ok;
    if (widget.product == null) {
      // Tambah baru
      ok = await widget.service.addProduct(
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        price: price,
        imageUrl: imageUrl,
        productLink: _linkCtrl.text.trim(),
        category: _selectedCategory,
        uploadedBy: widget.user.id,
      );
    } else {
      // Update
      ok = await widget.service.updateProduct(MarketplaceProduct(
        id: widget.product!.id,
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        price: price,
        imageUrl: imageUrl,
        productLink: _linkCtrl.text.trim(),
        category: _selectedCategory,
        uploadedBy: widget.user.id,
        createdAt: widget.product!.createdAt,
      ));
    }

    setState(() => _isSaving = false);

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? (widget.product == null ? 'Produk berhasil ditambahkan!' : 'Produk diperbarui!')
            : 'Gagal menyimpan produk'),
        backgroundColor: ok ? const Color(0xFF2E7D32) : Colors.red,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.97,
      builder: (context, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle bar
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text(
                    widget.product == null ? 'Tambah Produk' : 'Edit Produk',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Pilih Gambar ──────────────────────────
                      const Text('Gambar Produk *',
                          style: TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          height: 180,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          child: _isUploading
                              ? const Center(
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      CircularProgressIndicator(
                                          color: Color(0xFF2E7D32)),
                                      SizedBox(height: 8),
                                      Text('Mengupload ke Cloudinary...',
                                          style: TextStyle(
                                              color: Colors.grey,
                                              fontSize: 12)),
                                    ],
                                  ),
                                )
                              : _imageFile != null
                                  ? ClipRRect(
                                      borderRadius:
                                          BorderRadius.circular(14),
                                      child: Image.file(_imageFile!,
                                          fit: BoxFit.cover,
                                          width: double.infinity),
                                    )
                                  : _existingImageUrl.isNotEmpty
                                      ? Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              child: Image.network(
                                                  _existingImageUrl,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) =>
                                                      _pickImageHint()),
                                            ),
                                            Positioned(
                                              bottom: 8,
                                              right: 8,
                                              child: Container(
                                                padding: const EdgeInsets
                                                    .symmetric(
                                                    horizontal: 10,
                                                    vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: Colors.black54,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          20),
                                                ),
                                                child: const Text(
                                                    'Tap untuk ganti',
                                                    style: TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 11)),
                                              ),
                                            ),
                                          ],
                                        )
                                      : _pickImageHint(),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // ── Nama Produk ───────────────────────────
                      _label('Nama Produk *'),
                      _textField(
                        controller: _nameCtrl,
                        hint: 'cth. Pupuk Organik NPK 5kg',
                        validator: (v) =>
                            v!.trim().isEmpty ? 'Nama wajib diisi' : null,
                      ),
                      const SizedBox(height: 14),

                      // ── Kategori ──────────────────────────────
                      _label('Kategori'),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: _categories.map((cat) {
                          final selected = _selectedCategory == cat;
                          return ChoiceChip(
                            label: Text(cat,
                                style: TextStyle(
                                    fontSize: 12,
                                    color: selected
                                        ? Colors.white
                                        : Colors.black87)),
                            selected: selected,
                            onSelected: (_) =>
                                setState(() => _selectedCategory = cat),
                            selectedColor: const Color(0xFF2E7D32),
                            backgroundColor: Colors.grey[100],
                            side: BorderSide.none,
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),

                      // ── Deskripsi ─────────────────────────────
                      _label('Deskripsi'),
                      _textField(
                        controller: _descCtrl,
                        hint: 'Tuliskan keterangan produk...',
                        maxLines: 3,
                      ),
                      const SizedBox(height: 14),

                      // ── Harga ─────────────────────────────────
                      _label('Harga (Rp)'),
                      _textField(
                        controller: _priceCtrl,
                        hint: 'cth. 25000',
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 14),

                      // ── Link Produk ───────────────────────────
                      _label('Link Produk (Tokopedia/Shopee/dll)'),
                      _textField(
                        controller: _linkCtrl,
                        hint: 'https://...',
                        keyboardType: TextInputType.url,
                      ),
                      const SizedBox(height: 28),

                      // ── Tombol Simpan ─────────────────────────
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: _isSaving ? null : _save,
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white))
                              : const Icon(Icons.save_outlined),
                          label: Text(
                            _isSaving
                                ? 'Menyimpan...'
                                : (widget.product == null
                                    ? 'Simpan Produk'
                                    : 'Update Produk'),
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2E7D32),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                            elevation: 2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pickImageHint() => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_photo_alternate_outlined,
              size: 40, color: Colors.grey[400]),
          const SizedBox(height: 8),
          Text('Tap untuk pilih gambar',
              style: TextStyle(color: Colors.grey[500], fontSize: 13)),
          const SizedBox(height: 4),
          Text('Gambar akan diupload ke Cloudinary',
              style: TextStyle(color: Colors.grey[400], fontSize: 11)),
        ],
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: const TextStyle(
                fontWeight: FontWeight.w600, fontSize: 13)),
      );

  Widget _textField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) =>
      TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        validator: validator,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
          filled: true,
          fillColor: Colors.grey[50],
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[300]!),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[300]!),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF2E7D32), width: 1.5),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      );
}
