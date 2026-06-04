import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/community.dart';
import '../../services/community_service.dart';
import '../../services/auth_service.dart';
import 'channel_chat_screen.dart';

class CommunityDetailScreen extends StatefulWidget {
  final Community community;
  final CommunityService service;

  const CommunityDetailScreen({
    super.key,
    required this.community,
    required this.service,
  });

  @override
  State<CommunityDetailScreen> createState() => _CommunityDetailScreenState();
}

class _CommunityDetailScreenState extends State<CommunityDetailScreen>
    with SingleTickerProviderStateMixin {
  bool _isAdmin = false;
  bool _sidebarExpanded = true; // sidebar buka/tutup
  late AnimationController _animCtrl;
  late Animation<double> _widthAnim;

  static const double _sidebarExpanded_ = 220;
  static const double _sidebarCollapsed = 56;

  @override
  void initState() {
    super.initState();
    _checkAdmin();

    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _widthAnim = Tween<double>(
      begin: _sidebarExpanded_,
      end: _sidebarCollapsed,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  void _toggleSidebar() {
    setState(() => _sidebarExpanded = !_sidebarExpanded);
    if (_sidebarExpanded) {
      _animCtrl.reverse();
    } else {
      _animCtrl.forward();
    }
  }

  Future<void> _checkAdmin() async {
    final user = context.read<AuthService>().currentUser;
    if (user != null) {
      final isAdmin = await widget.service.isAdmin(user.id);
      final isCommunityAdmin = widget.community.adminIds.contains(user.id);
      if (mounted) setState(() => _isAdmin = isAdmin || isCommunityAdmin);
    }
  }

  void _showAddChannelDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Tambah Channel',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: 'Nama Channel',
                prefixText: '# ',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              decoration: InputDecoration(
                labelText: 'Deskripsi (opsional)',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await widget.service.addChannel(
                widget.community.id,
                nameCtrl.text.trim(),
                descCtrl.text.trim(),
              );
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;
    final isMember =
        user != null && widget.community.memberIds.contains(user.id);

    return Scaffold(
      backgroundColor: const Color(0xFF36393F),
      body: Row(
        children: [
          // ── SIDEBAR ─────────────────────────────────────────────────
          AnimatedBuilder(
            animation: _widthAnim,
            builder: (_, __) {
              final w = _sidebarExpanded
                  ? _sidebarExpanded_
                  : _widthAnim.value == _sidebarCollapsed
                      ? _sidebarCollapsed
                      : _widthAnim.value;
              final expanded = _sidebarExpanded;
              return Container(
                width: expanded ? _sidebarExpanded_ : _sidebarCollapsed,
                color: const Color(0xFF2E7D32),
                child: SafeArea(
                  child: Column(
                    children: [
                      // ── Header komunitas ──────────────────────────
                      InkWell(
                        onTap: _toggleSidebar,
                        child: Container(
                          height: 56,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: const BoxDecoration(
                            color: Color(0xFF256427),
                            border: Border(
                              bottom: BorderSide(
                                  color: Color(0xFF1E5220), width: 1),
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(
                                widget.community.iconEmoji,
                                style: const TextStyle(fontSize: 22),
                              ),
                              if (expanded) ...[
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    widget.community.name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const Icon(Icons.chevron_left,
                                    color: Colors.white70, size: 20),
                              ] else
                                const Spacer(),
                            ],
                          ),
                        ),
                      ),

                      // ── Home item ────────────────────────────────
                      _SidebarItem(
                        icon: Icons.home,
                        label: 'Home',
                        expanded: expanded,
                        onTap: () => Navigator.pop(context),
                      ),

                      const SizedBox(height: 8),

                      // ── Channel list ─────────────────────────────
                      Expanded(
                        child: StreamBuilder<List<CommunityChannel>>(
                          stream: widget.service
                              .getChannels(widget.community.id),
                          builder: (ctx, snap) {
                            final channels = snap.data ?? [];

                            return ListView(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 4),
                              children: [
                                // Label section
                                if (expanded)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        14, 8, 8, 4),
                                    child: Row(
                                      children: [
                                        const Text(
                                          'CHANNEL TEKS',
                                          style: TextStyle(
                                            color: Colors.white60,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                        const Spacer(),
                                        if (_isAdmin)
                                          GestureDetector(
                                            onTap: () =>
                                                _showAddChannelDialog(
                                                    context),
                                            child: const Icon(Icons.add,
                                                color: Colors.white60,
                                                size: 18),
                                          ),
                                      ],
                                    ),
                                  )
                                else if (_isAdmin)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 4),
                                    child: IconButton(
                                      onPressed: () =>
                                          _showAddChannelDialog(context),
                                      icon: const Icon(Icons.add,
                                          color: Colors.white60, size: 18),
                                    ),
                                  ),

                                // Channel tiles
                                ...channels.map((ch) => _ChannelSidebarTile(
                                      channel: ch,
                                      community: widget.community,
                                      service: widget.service,
                                      isMember: isMember,
                                      expanded: expanded,
                                    )),
                              ],
                            );
                          },
                        ),
                      ),

                      // ── Bottom: user info ─────────────────────────
                      if (user != null)
                        Container(
                          height: 52,
                          padding:
                              const EdgeInsets.symmetric(horizontal: 10),
                          color: const Color(0xFF256427),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 15,
                                backgroundColor: Colors.white24,
                                child: Text(
                                  user.name.isNotEmpty
                                      ? user.name[0].toUpperCase()
                                      : 'U',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              if (expanded) ...[
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    user.name,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),

          // ── RIGHT CONTENT ────────────────────────────────────────────
          Expanded(
            child: Column(
              children: [
                // Top bar
                SafeArea(
                  bottom: false,
                  child: Container(
                    color: const Color(0xFF2F3136),
                    padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
                    child: Row(
                      children: [
                        // Tombol toggle sidebar
                        IconButton(
                          icon: Icon(
                            _sidebarExpanded
                                ? Icons.menu_open
                                : Icons.menu,
                            color: Colors.white70,
                          ),
                          onPressed: _toggleSidebar,
                        ),
                        Text(
                          widget.community.iconEmoji,
                          style: const TextStyle(fontSize: 20),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.community.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Join/Leave
                        if (user != null)
                          TextButton(
                            style: TextButton.styleFrom(
                              backgroundColor: isMember
                                  ? Colors.red.withValues(alpha: 0.2)
                                  : const Color(0xFF2E7D32),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                            ),
                            onPressed: () async {
                              if (isMember) {
                                await widget.service.leaveCommunity(
                                    widget.community.id, user.id);
                              } else {
                                await widget.service.joinCommunity(
                                    widget.community.id, user.id);
                              }
                            },
                            child: Text(
                              isMember ? 'Keluar' : 'Gabung',
                              style: TextStyle(
                                color: isMember
                                    ? Colors.redAccent
                                    : Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // Welcome area
                Expanded(
                  child: Container(
                    color: const Color(0xFF36393F),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            widget.community.iconEmoji,
                            style: const TextStyle(fontSize: 64),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Selamat datang di\n${widget.community.name}!',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              widget.community.description,
                              style: const TextStyle(
                                  color: Color(0xFF72767D), fontSize: 14),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${widget.community.memberIds.length} anggota',
                            style: const TextStyle(
                                color: Color(0xFF72767D), fontSize: 13),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Pilih channel di sidebar untuk mulai chat',
                            style: TextStyle(
                                color: Color(0xFF72767D), fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── SIDEBAR ITEM (Home, dll) ───────────────────────────────────────────────────
class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool expanded;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.expanded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 22),
            if (expanded) ...[
              const SizedBox(width: 12),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── CHANNEL SIDEBAR TILE ──────────────────────────────────────────────────────
class _ChannelSidebarTile extends StatelessWidget {
  final CommunityChannel channel;
  final Community community;
  final CommunityService service;
  final bool isMember;
  final bool expanded;

  const _ChannelSidebarTile({
    required this.channel,
    required this.community,
    required this.service,
    required this.isMember,
    required this.expanded,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        if (!isMember) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Gabung komunitas dulu untuk chat!'),
            backgroundColor: Colors.orange,
          ));
          return;
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChannelChatScreen(
              channel: channel,
              community: community,
              service: service,
            ),
          ),
        );
      },
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          color: Colors.transparent,
        ),
        child: Row(
          children: [
            const Text(
              '#',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (expanded) ...[
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  channel.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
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
}
