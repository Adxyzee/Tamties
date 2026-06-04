import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/affiliate_provider.dart';
import '../services/auth_service.dart';
import '../services/link_preview_service.dart';
import '../services/cloudinary_service.dart';
import '../models/user.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class AffiliateProductScreen extends StatefulWidget {
  final String communityId;
  final String communityName;

  const AffiliateProductScreen({
    super.key,
    required this.communityId,
    required this.communityName,
  });

  @override
  State<AffiliateProductScreen> createState() => _AffiliateProductScreenState();
}

class _AffiliateProductScreenState extends State<AffiliateProductScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AffiliateProvider>().fetchProducts(communityId: widget.communityId);
    });
  }

  String _getMerchantName(String link) {
    final lowerLink = link.toLowerCase();
    if (lowerLink.contains('shopee')) return 'Shopee';
    if (lowerLink.contains('lazada')) return 'Lazada';
    if (lowerLink.contains('tokopedia')) return 'Tokopedia';
    if (lowerLink.contains('tiktok')) return 'TikTok Shop';
    if (lowerLink.contains('amazon')) return 'Amazon';
    return 'Merchant';
  }

  Color _getMerchantColor(String link) {
    final name = _getMerchantName(link);
    switch (name) {
      case 'Shopee': return Colors.orange;
      case 'Lazada': return Colors.blue.shade900;
      case 'Tokopedia': return Colors.green;
      case 'TikTok Shop': return Colors.black;
      default: return Colors.grey;
    }
  }

  void _showAddProductDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AddProductSheet(communityId: widget.communityId),
    ).then((_) {
      // Refresh product list after sheet closes
      context.read<AffiliateProvider>().fetchProducts(communityId: widget.communityId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthService>().currentUser?.role == UserRole.admin;

    return Scaffold(
      appBar: AppBar(
        title: Text('Produk ${widget.communityName}'),
        actions: [
          if (isAdmin)
            IconButton(
              onPressed: _showAddProductDialog,
              icon: const Icon(Icons.add_link),
            ),
        ],
      ),
      body: Consumer<AffiliateProvider>(
        builder: (ctx, affiliateProvider, _) {
          if (affiliateProvider.isLoading && affiliateProvider.products.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)));
          }

          if (affiliateProvider.products.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_bag_outlined, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'Belum ada rekomendasi produk di ${widget.communityName}',
                    style: const TextStyle(fontSize: 16, color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                  if (isAdmin) ...[
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _showAddProductDialog,
                      icon: const Icon(Icons.add),
                      label: const Text('Tambah Link Produk'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => affiliateProvider.fetchProducts(communityId: widget.communityId),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: affiliateProvider.products.length,
              itemBuilder: (ctx, i) {
                final product = affiliateProvider.products[i];
                final merchantName = _getMerchantName(product.affiliateLink);
                final merchantColor = _getMerchantColor(product.affiliateLink);

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      final uri = Uri.parse(product.affiliateLink);
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Product Image
                          Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: product.imageUrl.isNotEmpty
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      product.imageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, color: Colors.grey),
                                    ),
                                  )
                                : const Icon(Icons.image_outlined, color: Colors.grey, size: 40),
                          ),
                          const SizedBox(width: 16),
                          // Details
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: merchantColor.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        merchantName,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: merchantColor,
                                        ),
                                      ),
                                    ),
                                    if (isAdmin)
                                      IconButton(
                                        constraints: const BoxConstraints(),
                                        padding: EdgeInsets.zero,
                                        icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                                        onPressed: () => affiliateProvider.deleteProduct(product.id),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  product.name,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Rp ${product.price.toStringAsFixed(0)}',
                                  style: const TextStyle(fontSize: 15, color: Color(0xFF2E7D32), fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(Icons.open_in_new, size: 14, color: Colors.blue),
                                    const SizedBox(width: 4),
                                    const Text(
                                      'Beli Sekarang',
                                      style: TextStyle(fontSize: 12, color: Colors.blue, fontWeight: FontWeight.bold),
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
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton(
              onPressed: _showAddProductDialog,
              backgroundColor: const Color(0xFF2E7D32),
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
    );
  }
}

// ── ADD PRODUCT BOTTOM SHEET ────────────────────────────────────────────────
class _AddProductSheet extends StatefulWidget {
  final String communityId;
  const _AddProductSheet({required this.communityId});

  @override
  State<_AddProductSheet> createState() => _AddProductSheetState();
}

class _AddProductSheetState extends State<_AddProductSheet> {
  final _linkCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();

  // Auto-fetched data
  String _imageUrl = '';
  String _description = '';
  String _category = 'Umum';

  bool _isFetching = false;
  bool _isSaving = false;
  bool _isUploading = false;
  File? _selectedImage;

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
        _isUploading = true;
      });

      final url = await CloudinaryService.uploadImage(_selectedImage!);
      
      setState(() {
        if (url != null) {
          _imageUrl = url;
        }
        _isUploading = false;
      });

      if (url == null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal mengunggah gambar ke Cloudinary')),
        );
      }
    }
  }

  @override
  void dispose() {
    _linkCtrl.dispose();
    _titleCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchFromLink() async {
    final url = _linkCtrl.text.trim();
    if (url.isEmpty || !url.startsWith('http')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan URL produk yang valid')),
      );
      return;
    }

    setState(() => _isFetching = true);

    final meta = await LinkPreviewService.fetchProductMetadata(url);

    // Auto-fill title & price kalau masih kosong
    if (_titleCtrl.text.isEmpty && (meta['title'] ?? '').isNotEmpty) {
      _titleCtrl.text = meta['title']!;
    }
    if (_priceCtrl.text.isEmpty && (meta['price'] ?? '').isNotEmpty) {
      _priceCtrl.text = meta['price']!;
    }
    // _imageUrl = meta['image'] ?? ''; // Disabled auto-generate as requested
    _description = meta['description'] ?? '';
    _category = _detectCategory(url, _titleCtrl.text);

    setState(() => _isFetching = false);
  }

  Future<void> _saveProduct() async {
    final url = _linkCtrl.text.trim();
    final title = _titleCtrl.text.trim();
    final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;

    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Link produk wajib diisi')),
      );
      return;
    }
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama produk wajib diisi')),
      );
      return;
    }
    if (_imageUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gambar produk wajib diunggah')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final provider = context.read<AffiliateProvider>();
    final success = await provider.addProduct(
      name: title,
      category: _category,
      price: price,
      imageUrl: _imageUrl,
      description: _description,
      affiliateLink: url,
      communityId: widget.communityId,
      commission: 0,
    );

    if (mounted) {
      setState(() => _isSaving = false);
      if (success) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Produk "$title" berhasil disimpan!'),
            backgroundColor: const Color(0xFF2E7D32),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan: ${provider.error ?? "Unknown error"}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _detectCategory(String url, String title) {
    final lower = '$url $title'.toLowerCase();
    if (lower.contains('benih') || lower.contains('seed')) return 'Benih';
    if (lower.contains('pupuk') || lower.contains('fertilizer')) return 'Pupuk';
    if (lower.contains('pot')) return 'Pot';
    if (lower.contains('alat') || lower.contains('tool') || lower.contains('spray')) return 'Alat Kebun';
    if (lower.contains('tanah') || lower.contains('soil')) return 'Media Tanam';
    return 'Umum';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Tambah Link Produk',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            // Body
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── LINK INPUT + FETCH ──────────────────────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _linkCtrl,
                          keyboardType: TextInputType.url,
                          decoration: InputDecoration(
                            labelText: 'Link Produk',
                            hintText: 'https://shopee.co.id/...',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            prefixIcon: const Icon(Icons.link, size: 20),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _isFetching ? null : _fetchFromLink,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2E7D32),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          child: _isFetching
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.auto_awesome, size: 20),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tempel link lalu tekan ✨ untuk ambil info otomatis',
                    style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                  ),
                  const SizedBox(height: 16),

                  // ── IMAGE PICKER ───────────────────────────────────
                  const Text(
                    'Gambar Produk',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _isUploading ? null : _pickAndUploadImage,
                    child: Container(
                      height: 150,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: _isUploading
                          ? const Center(child: CircularProgressIndicator())
                          : _imageUrl.isNotEmpty
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Stack(
                                    children: [
                                      Image.network(
                                        _imageUrl,
                                        width: double.infinity,
                                        height: 150,
                                        fit: BoxFit.cover,
                                      ),
                                      Positioned(
                                        right: 8,
                                        top: 8,
                                        child: CircleAvatar(
                                          backgroundColor: Colors.black54,
                                          radius: 16,
                                          child: IconButton(
                                            icon: const Icon(Icons.edit, size: 16, color: Colors.white),
                                            onPressed: _pickAndUploadImage,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_photo_alternate_outlined, size: 40, color: Colors.grey[400]),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Klik untuk upload gambar manual',
                                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                    ),
                                  ],
                                ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── TITLE (manual input) ────────────────────────────
                  TextField(
                    controller: _titleCtrl,
                    decoration: InputDecoration(
                      labelText: 'Nama Produk *',
                      hintText: 'Contoh: Benih Tomat Cherry',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      prefixIcon: const Icon(Icons.label, size: 20),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── HARGA (manual input) ───────────────────────────
                  TextField(
                    controller: _priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Harga (Rp)',
                      hintText: 'Contoh: 25000',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      prefixIcon: const Icon(Icons.attach_money, size: 20),
                      suffixText: 'Rp',
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── SAVE BUTTON ────────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ? null : _saveProduct,
                      icon: _isSaving
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.save),
                      label: Text(
                        _isSaving ? 'Menyimpan...' : 'Simpan Produk',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlatformChip extends StatelessWidget {
  final String name;
  final Color color;
  const _PlatformChip(this.name, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(name, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
    );
  }
}
