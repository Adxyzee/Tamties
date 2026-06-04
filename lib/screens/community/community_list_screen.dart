import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/community.dart';
import '../../models/user.dart';
import '../../services/community_service.dart';
import '../../services/auth_service.dart';
import '../../services/accessibility_tts_service.dart';
import '../../services/voice_input_service.dart';
import '../../services/cloudinary_service.dart';
import '../../providers/affiliate_provider.dart';
import '../../widgets/voice_input_button.dart';
import 'package:intl/intl.dart';
import 'request_community_screen.dart';
import 'admin_panel_screen.dart';
import '../affiliate_product_screen.dart';
import '../marketplace_screen.dart';
import '../../widgets/main_scaffold.dart';

class CommunityListScreen extends StatefulWidget {
  const CommunityListScreen({super.key});

  @override
  State<CommunityListScreen> createState() => _CommunityListScreenState();
}

class _CommunityListScreenState extends State<CommunityListScreen> {
  final CommunityService _service = CommunityService();
  Community? _selectedCommunity;
  CommunityChannel? _selectedChannel;
  bool _isSearching = true;
  String _searchQuery = '';
  final TextEditingController _messageController = TextEditingController();
  bool _isSidebarExpanded = true;
  bool _isUploadingImage = false;

  // Sidebar tabs
  // - home: tampilkan right area "explore communities"
  // - market: tampilkan channel market dari community yang sedang dipilih (wajib select dulu)
  // - community: tampilkan channel komunitas biasa dari community yang sedang dipilih
  int _activeSidebarTab = 0; // 0=home, 1=market, 2=community





  Future<void> _pickAndUploadImage(AppUser user) async {
    if (_selectedChannel == null || _selectedCommunity == null) return;

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked == null) return;

      setState(() => _isUploadingImage = true);

      final file = File(picked.path);
      final imageUrl = await CloudinaryService.uploadImage(file);

      setState(() => _isUploadingImage = false);

      if (imageUrl != null) {
        _service.sendMessage(
          channelId: _selectedChannel!.id,
          communityId: _selectedCommunity!.id,
          senderId: user.id,
          senderName: user.name,
          content: imageUrl,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal mengupload gambar')),
        );
      }
    } catch (e) {
      setState(() => _isUploadingImage = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _seedChannelsIfEmpty(
      String communityId, List<CommunityChannel> channels) async {
    if (channels.length <= 1) {
      // only has 'umum' or empty
      await _service.addChannel(
          communityId, 'Market - room 1', 'Khusus Market');
      await _service.addChannel(
          communityId, 'Market - room 2', 'Khusus Market');
      await _service.addChannel(
          communityId, 'Market - room 3', 'Khusus Market');
      await _service.addChannel(
          communityId, 'Community - room 1', 'Community Biasa');
      await _service.addChannel(
          communityId, 'Community - room 2', 'Community Biasa');
      await _service.addChannel(
          communityId, 'Community - room 3', 'Community Biasa');
    }
  }

  String _formatChannelName(String name) {
    String normalized =
        name.replaceAll(RegExp(r'-+'), ' '); // e.g., "market room 1"
    if (normalized.startsWith('market')) {
      return normalized.replaceFirst('market', 'Market -'); // "Market - room 1"
    }
    if (normalized.startsWith('community')) {
      return normalized.replaceFirst(
          'community', 'Community -'); // "Community - room 1"
    }
    if (normalized.isEmpty) return '';
    return normalized[0].toUpperCase() + normalized.substring(1);
  }

  Widget _buildSidebarItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 28),
            if (_isSidebarExpanded) ...[
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSidebarCommunityItem(Community comm) {
    final isActive = !_isSearching && _selectedCommunity?.id == comm.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Tooltip(
        message: comm.name,
        child: GestureDetector(
          onTap: () {
            setState(() {
              _isSearching = false;
              _selectedCommunity = comm;
              _selectedChannel = null;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11),
            child: Row(
              mainAxisAlignment: _isSidebarExpanded
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color:
                        isActive ? Colors.white : Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    comm.iconEmoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
                if (_isSidebarExpanded) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      comm.name,
                      style: TextStyle(
                        color: isActive ? Colors.white : Colors.white70,
                        fontSize: 16,
                        fontWeight:
                            isActive ? FontWeight.bold : FontWeight.normal,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryHeader({
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 28),
          if (_isSidebarExpanded) ...[
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChannelItem(CommunityChannel ch) {
    final isActive = _selectedChannel?.id == ch.id;
    final displayName = _formatChannelName(ch.name);

    return InkWell(
      onTap: () {
        setState(() {
          _selectedChannel = ch;
        });
      },
      child: Container(
        color: isActive ? Colors.white.withOpacity(0.15) : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            const Icon(
              Icons.tag,
              color: Colors.white,
              size: 24,
            ),
            if (_isSidebarExpanded) ...[
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  displayName,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Navigasi ke halaman daftar produk affiliate komunitas tertentu.
  void _openProductPage(
      BuildContext context, String communityId, String communityName) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AffiliateProductScreen(
          communityId: communityId,
          communityName: communityName,
        ),
      ),
    );
  }

  /// Navigasi ke halaman Marketplace
  void _openMarketplace(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MarketplaceScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: Text('Harap login.')));
    }

    return MainScaffold(
      showBackButton: true,
      actions: [
        _HeaderProductButton(
          communityId: _selectedCommunity?.id ?? '',
          communityName: _selectedCommunity?.name ?? '',
          isSearching: _isSearching,
          onOpenProducts: _openProductPage,
        ),
        const SizedBox(width: 8),
      ],
      body: Row(
        children: [
              // ── COLLAPSIBLE LEFT SIDEBAR ──
          // Biar expand/collapse nggak "ngacak" layout halaman kanan,
          // lebar sidebar dianimasikan, tapi konten kanan tetap diukur dengan Expanded.
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: _isSidebarExpanded ? 240 : 70,
            color: const Color(0xFF558B2F),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                // Sidebar Header with Toggle button and Community Info
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (_isSidebarExpanded)
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _isSearching = true;
                                _selectedCommunity = null;
                                _selectedChannel = null;
                              });
                            },
                            child: Row(
                              children: [
                                Text(
                                  _selectedCommunity?.iconEmoji ?? '🌱',
                                  style: const TextStyle(fontSize: 20),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _selectedCommunity?.name ?? 'Jelajahi',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _isSearching = true;
                              _selectedCommunity = null;
                              _selectedChannel = null;
                            });
                          },
                          child: Center(
                            child: Text(
                              _selectedCommunity?.iconEmoji ?? '🌱',
                              style: const TextStyle(fontSize: 24),
                            ),
                          ),
                        ),
                      IconButton(
                        icon: Icon(
                          _isSidebarExpanded
                              ? Icons.chevron_left
                              : Icons.chevron_right,
                          color: Colors.white,
                        ),
                        onPressed: () {
                          setState(() {
                            _isSidebarExpanded = !_isSidebarExpanded;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Divider(color: Colors.white.withOpacity(0.3)),

                // ── SIDEBAR TOP TABS (Home / Market / Community) ──
                _buildSidebarItem(
                  icon: Icons.home,
                  label: 'Home',
                  onTap: () {
                    setState(() {
                      _activeSidebarTab = 0;
                      _isSearching = true;
                      _selectedChannel = null;
                    });
                  },
                ),
                _buildSidebarItem(
                  icon: Icons.storefront,
                  label: 'Market',
                  onTap: () {
                    setState(() {
                      _activeSidebarTab = 1;
                      // market list hanya muncul setelah pilih community
                      // (sesuai requirement kamu: must join dulu baru ada di bawah ikon)
                      _isSearching = false;
                      _selectedChannel = null;
                    });
                  },
                ),
                _buildSidebarItem(
                  icon: Icons.people,
                  label: 'Community',
                  onTap: () {
                    setState(() {
                      _activeSidebarTab = 2;
                      _isSearching = false;
                      _selectedChannel = null;
                    });
                  },
                ),

                const SizedBox(height: 8),

                // ── LIST BELOW ICON (Home / Market / Community) ──
                // Catatan:
                // - Hindari setState berulang saat build (source error 'setState called during build')
                // - Hindari overflow dengan memaksa layout mengikuti constraints
                Expanded(
                  child: StreamBuilder<List<Community>>(
                    stream: _service.getApprovedCommunities(),
                    builder: (context, snap) {
                      if (!snap.hasData) return const SizedBox();
                      final myCommunities = snap.data!
                          .where((c) => c.memberIds.contains(user.id))
                          .toList();

                      // HOME: tampilkan daftar komunitas yang user ikut
                      if (_activeSidebarTab == 0) {
                        return Column(
                          children: [
                            if (_isSidebarExpanded)
                              const Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                child: Text(
                                  'KOMUNITAS SAYA',
                                  style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            Expanded(
                              child: ListView.builder(
                                itemCount: myCommunities.length,
                                itemBuilder: (context, index) {
                                  final comm = myCommunities[index];
                                  return _buildSidebarCommunityItem(comm);
                                },
                              ),
                            ),
                          ],
                        );
                      }

                      // MARKET / COMMUNITY: butuh community terpilih
                      if (_selectedCommunity == null) {
                        // Jangan setState otomatis di build agar tidak loop
                        return const Center(
                          child: Text(
                            'Pilih Community dulu',
                            style: TextStyle(color: Colors.white70),
                          ),
                        );
                      }

                      return StreamBuilder<List<CommunityChannel>>(
                        stream: _service.getChannels(_selectedCommunity!.id),
                        builder: (context, chanSnap) {
                          if (!chanSnap.hasData) return const SizedBox();
                          final channels = chanSnap.data!;

                          if (channels.length <= 1) {
                            // seed channel hanya sekali per load kecil (hindari setState)
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              _seedChannelsIfEmpty(
                                  _selectedCommunity!.id, channels);
                            });
                          }

                          final isMarketTab = _activeSidebarTab == 1;
                          final list = channels
                              .where((ch) => isMarketTab
                                  ? ch.name.toLowerCase().contains('market')
                                  : !ch.name.toLowerCase().contains('market'))
                              .toList();

                          // pilih default channel pertama yang sesuai tab (tanpa loop setState)
                          final shouldInitChannel =
                              _selectedChannel == null && list.isNotEmpty;
                          if (shouldInitChannel) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (!mounted) return;
                              if (_selectedChannel != null) return;
                              setState(() {
                                _selectedChannel = list.first;
                              });
                            });
                          }

                          return ListView(
                            padding: EdgeInsets.zero,
                            children: [
                              _buildCategoryHeader(
                                icon: isMarketTab
                                    ? Icons.storefront
                                    : Icons.people,
                                label: isMarketTab ? 'Market' : 'Community',
                              ),
                              ...list.map((ch) => _buildChannelItem(ch)),
                            ],
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // ── RIGHT AREA ──
          Expanded(
            child: Container(
              color: Colors.white,
              child: _isSearching
                  ? _buildExploreCommunities(user)
                  : _buildCommunityChat(user),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExploreCommunities(AppUser user) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              )
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Jelajahi Komunitas',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      if (user.role == UserRole.admin)
                        IconButton(
                          icon: const Icon(Icons.admin_panel_settings,
                              color: Color(0xFF2E7D32)),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    AdminPanelScreen(service: _service),
                              ),
                            );
                          },
                        ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline,
                            color: Color(0xFF2E7D32)),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => RequestCommunityScreen(
                                  service: _service, user: user),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: 'Cari komunitas...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Community>>(
            stream: _service.getApprovedCommunities(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              var communities = snap.data ?? [];
              if (_searchQuery.isNotEmpty) {
                communities = communities
                    .where((c) => c.name
                        .toLowerCase()
                        .contains(_searchQuery.toLowerCase()))
                    .toList();
              }

              if (communities.isEmpty) {
                return const Center(
                    child: Text('Tidak ada komunitas ditemukan.'));
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: communities.length,
                itemBuilder: (context, index) {
                  final comm = communities[index];
                  final isMember = comm.memberIds.contains(user.id);
                  return Card(
                    elevation: 0,
                    color: Colors.grey[50],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.grey[200]!),
                    ),
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Text(comm.iconEmoji,
                              style: const TextStyle(fontSize: 28)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  comm.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${comm.memberIds.length} anggota',
                                  style: TextStyle(
                                      fontSize: 12, color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isMember
                                  ? Colors.grey[300]
                                  : const Color(0xFF2E7D32),
                              foregroundColor:
                                  isMember ? Colors.black54 : Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20)),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                            ),
                            onPressed: () async {
                              if (isMember) {
                                await _service.leaveCommunity(comm.id, user.id);
                              } else {
                                await _service.joinCommunity(comm.id, user.id);
                              }
                            },
                            child: Text(isMember ? 'Keluar' : 'Gabung'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCommunityChat(AppUser user) {
    if (_selectedCommunity == null) return const SizedBox();

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              )
            ],
          ),
          child: Row(
            children: [
              Text(_selectedCommunity!.iconEmoji,
                  style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _selectedChannel != null
                      ? '${_selectedCommunity!.name} > #${_formatChannelName(_selectedChannel!.name)}'
                      : _selectedCommunity!.name,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _selectedChannel == null
              ? const Center(child: Text('Pilih channel'))
              : StreamBuilder<List<ChatMessage>>(
                  stream: _service.getMessages(_selectedChannel!.id),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final msgs = snap.data ?? [];
                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: msgs.length,
                      itemBuilder: (context, index) {
                        final msg = msgs[index];
                        final isMe = msg.senderId == user.id;
                        return _buildChatBubble(msg, isMe);
                      },
                    );
                  },
                ),
        ),
        if (_selectedChannel != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey[200]!)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        _isUploadingImage
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Color(0xFF558B2F)),
                                  ),
                                ),
                              )
                            : IconButton(
                                icon: const Icon(Icons.add_photo_alternate,
                                    color: Color(0xFF558B2F)),
                                onPressed: () => _pickAndUploadImage(user),
                              ),
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _messageController,
                                  decoration: const InputDecoration(
                                    hintText: 'Ketik Sesuatu...',
                                    hintStyle: TextStyle(color: Colors.black38),
                                    border: InputBorder.none,
                                  ),
                                  onSubmitted: (_) => _sendMessage(user),
                                ),
                              ),
                              VoiceInputButton(
                                controller: _messageController,
                                prompt: 'Bicarakan pesan Anda',
                                onComplete: () => _sendMessage(user),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _sendMessage(user),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: Color(0xFF558B2F),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.send, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildChatBubble(ChatMessage msg, bool isMe) {
    final isImage = msg.content.startsWith('http') &&
        (msg.content.contains('res.cloudinary.com') ||
            msg.content.contains('.png') ||
            msg.content.contains('.jpg') ||
            msg.content.contains('.jpeg') ||
            msg.content.contains('.webp'));

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: () {
          final tts = AccessibilityTtsService();
          final textToRead = isImage
              ? (isMe
                  ? 'Anda mengirim gambar'
                  : '${msg.senderName} mengirim gambar')
              : (isMe
                  ? 'Anda: ${msg.content}'
                  : '${msg.senderName}: ${msg.content}');
          tts.speak(textToRead);
        },
        child: Row(
          mainAxisAlignment:
              isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe) ...[
              CircleAvatar(
                radius: 16,
                backgroundColor: Colors.orange[200],
                child: Text(
                  msg.senderName.isNotEmpty
                      ? msg.senderName[0].toUpperCase()
                      : 'U',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Column(
                crossAxisAlignment:
                    isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  if (!isMe)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4, left: 4),
                      child: Text(
                        msg.senderName,
                        style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                            fontWeight: FontWeight.w500),
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: isMe ? const Color(0xFF7CB342) : Colors.grey[200],
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isMe ? 16 : 4),
                        bottomRight: Radius.circular(isMe ? 4 : 16),
                      ),
                    ),
                    child: isImage
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              msg.content,
                              height: 200,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Text('Gagal memuat gambar'),
                            ),
                          )
                        : Text(
                            msg.content,
                            style: TextStyle(
                              color: isMe ? Colors.white : Colors.black87,
                              fontSize: 14,
                            ),
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4, right: 4, left: 4),
                    child: Text(
                      DateFormat('HH:mm').format(msg.createdAt),
                      style:
                          const TextStyle(fontSize: 10, color: Colors.black38),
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

  void _sendMessage(AppUser user) {
    final text = _messageController.text.trim();
    if (text.isEmpty || _selectedChannel == null || _selectedCommunity == null)
      return;

    _service.sendMessage(
      channelId: _selectedChannel!.id,
      communityId: _selectedCommunity!.id,
      senderId: user.id,
      senderName: user.name,
      content: text,
    );
    _messageController.clear();
  }
}

// ── TOMBOL PRODUK DI HEADER ───────────────────────────────────────────────────
class _HeaderProductButton extends StatelessWidget {
  final String communityId;
  final String communityName;
  final bool isSearching;
  final void Function(BuildContext, String, String) onOpenProducts;

  const _HeaderProductButton({
    required this.communityId,
    required this.communityName,
    required this.isSearching,
    required this.onOpenProducts,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<AffiliateProvider>(
      builder: (ctx, provider, _) {
        if (isSearching) {
          return _buildButton(
            context: context,
            label: 'Produk',
            count: null,
            onTap: () => onOpenProducts(context, '', 'Semua Komunitas'),
          );
        }

        return FutureBuilder(
          future: provider.fetchProducts(communityId: communityId),
          builder: (_, __) {
            final count = provider.products
                .where((p) => p.communityId == communityId)
                .length;
            return _buildButton(
              context: context,
              label: 'Produk',
              count: count > 0 ? count : null,
              onTap: () => onOpenProducts(context, communityId, communityName),
            );
          },
        );
      },
    );
  }

  Widget _buildButton({
    required BuildContext context,
    required String label,
    required int? count,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF2E7D32).withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF2E7D32).withOpacity(0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.shopping_bag_outlined,
              color: Color(0xFF2E7D32),
              size: 16,
            ),
            const SizedBox(width: 4),
            Text(
              count != null ? '$label ($count)' : label,
              style: const TextStyle(
                color: Color(0xFF2E7D32),
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── SIDEBAR ICON ──────────────────────────────────────────────────────────────
class _SidebarIcon extends StatelessWidget {
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;
  final String? tooltip;

  const _SidebarIcon({
    required this.icon,
    this.isActive = false,
    required this.onTap,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final child = GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: isActive ? Colors.white : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: isActive ? const Color(0xFF558B2F) : Colors.white,
          size: 28,
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: child);
    }
    return child;
  }
}
