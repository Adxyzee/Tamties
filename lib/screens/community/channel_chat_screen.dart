import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/community.dart';
import '../../services/community_service.dart';
import '../../services/auth_service.dart';
import '../../providers/affiliate_provider.dart';
import '../affiliate_product_screen.dart';

class ChannelChatScreen extends StatefulWidget {
  final CommunityChannel channel;
  final Community community;
  final CommunityService service;

  const ChannelChatScreen({
    super.key,
    required this.channel,
    required this.community,
    required this.service,
  });

  @override
  State<ChannelChatScreen> createState() => _ChannelChatScreenState();
}

class _ChannelChatScreenState extends State<ChannelChatScreen> {
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  bool _isSending = false;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _checkAdmin();
  }

  Future<void> _checkAdmin() async {
    final user = context.read<AuthService>().currentUser;
    if (user != null) {
      final isAdmin = await widget.service.isAdmin(user.id);
      final isCommunityAdmin =
          widget.community.adminIds.contains(user.id);
      if (mounted) {
        setState(() => _isAdmin = isAdmin || isCommunityAdmin);
      }
    }
  }

  Future<void> _sendMessage() async {
    final user = context.read<AuthService>().currentUser;
    if (user == null || _msgCtrl.text.trim().isEmpty || _isSending) return;

    setState(() => _isSending = true);
    await widget.service.sendMessage(
      channelId: widget.channel.id,
      communityId: widget.community.id,
      senderId: user.id,
      senderName: user.name,
      content: _msgCtrl.text.trim(),
    );
    _msgCtrl.clear();
    setState(() => _isSending = false);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _confirmDelete(BuildContext context, String messageId) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Pesan'),
        content: const Text('Yakin ingin menghapus pesan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              await widget.service
                  .deleteMessage(widget.channel.id, messageId);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Hapus',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  /// Buka halaman produk affiliate untuk komunitas ini.
  void _openProductPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AffiliateProductScreen(
          communityId: widget.community.id,
          communityName: widget.community.name,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFF36393F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2F3136),
        foregroundColor: Colors.white,
        elevation: 1,
        title: Row(
          children: [
            const Text(
              '#',
              style: TextStyle(
                  color: Color(0xFF72767D),
                  fontSize: 22,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 6),
            Text(
              widget.channel.name,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16),
            ),
          ],
        ),
        actions: [
          // ── TOMBOL PRODUK AFFILIATE di header channel ──
          Consumer<AffiliateProvider>(
            builder: (ctx, provider, _) {
              final count = provider.products
                  .where((p) => p.communityId == widget.community.id)
                  .length;

              return GestureDetector(
                onTap: _openProductPage,
                child: Container(
                  margin: const EdgeInsets.symmetric(
                      vertical: 10, horizontal: 4),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E7D32).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: const Color(0xFF66BB6A).withOpacity(0.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.shopping_bag_outlined,
                        color: Color(0xFF66BB6A),
                        size: 15,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        count > 0 ? 'Produk ($count)' : 'Produk',
                        style: const TextStyle(
                          color: Color(0xFF66BB6A),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12, left: 4),
            child: Row(
              children: [
                Text(
                  widget.community.iconEmoji,
                  style: const TextStyle(fontSize: 18),
                ),
                const SizedBox(width: 6),
                Text(
                  widget.community.name,
                  style: const TextStyle(
                      color: Color(0xFF72767D), fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: widget.service.getMessages(widget.channel.id),
              builder: (ctx, snap) {
                if (snap.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Error: ${snap.error}',
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator(
                          color: Colors.white));
                }
                final messages = snap.data ?? [];
                if (messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('#',
                            style: TextStyle(
                                color: Color(0xFF72767D),
                                fontSize: 60,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        Text(
                          'Mulai percakapan di #${widget.channel.name}!',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.channel.description.isNotEmpty
                              ? widget.channel.description
                              : 'Ini adalah awal dari channel ini.',
                          style: const TextStyle(
                              color: Color(0xFF72767D),
                              fontSize: 14),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_scrollCtrl.hasClients) {
                    _scrollCtrl
                        .jumpTo(_scrollCtrl.position.maxScrollExtent);
                  }
                });

                return ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  itemCount: messages.length,
                  itemBuilder: (ctx, i) {
                    final msg = messages[i];
                    final isMe = user?.id == msg.senderId;
                    final showName =
                        i == 0 || messages[i - 1].senderId != msg.senderId;

                    return _MessageBubble(
                      message: msg,
                      isMe: isMe,
                      showName: showName,
                      canDelete: isMe || _isAdmin,
                      onDelete: () => _confirmDelete(context, msg.id),
                    );
                  },
                );
              },
            ),
          ),
          // Input box
          Container(
            color: const Color(0xFF40444B),
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF484C52),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: TextField(
                      controller: _msgCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText:
                            'Pesan ke #${widget.channel.name}',
                        hintStyle: const TextStyle(
                            color: Color(0xFF72767D)),
                        border: InputBorder.none,
                      ),
                      maxLines: null,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _isSending ? null : _sendMessage,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _isSending
                          ? const Color(0xFF72767D)
                          : const Color(0xFF2E7D32),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: _isSending
                        ? const Center(
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white),
                            ),
                          )
                        : const Icon(Icons.send,
                            color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMe;
  final bool showName;
  final bool canDelete;
  final VoidCallback onDelete;

  const _MessageBubble({
    required this.message,
    required this.isMe,
    required this.showName,
    required this.canDelete,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: showName ? 12 : 2, bottom: 2),
      child: GestureDetector(
        onLongPress: canDelete ? onDelete : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showName)
              CircleAvatar(
                radius: 18,
                backgroundColor: _colorFromName(message.senderName),
                child: Text(
                  message.senderName.isNotEmpty
                      ? message.senderName[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold),
                ),
              )
            else
              const SizedBox(width: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showName)
                    Row(
                      children: [
                        Text(
                          message.senderName,
                          style: TextStyle(
                            color: isMe
                                ? const Color(0xFF43B581)
                                : const Color(0xFF7289DA),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatTime(message.createdAt),
                          style: const TextStyle(
                              color: Color(0xFF72767D), fontSize: 11),
                        ),
                      ],
                    ),
                  const SizedBox(height: 2),
                  Text(
                    message.content,
                    style: const TextStyle(
                        color: Color(0xFFDCDDDE),
                        fontSize: 15,
                        height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _colorFromName(String name) {
    const colors = [
      Color(0xFF7289DA),
      Color(0xFF43B581),
      Color(0xFFFAA61A),
      Color(0xFFF04747),
      Color(0xFF593695),
      Color(0xFF1ABC9C),
    ];
    if (name.isEmpty) return colors[0];
    return colors[name.codeUnitAt(0) % colors.length];
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) {
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } else if (diff.inDays == 1) {
      return 'Kemarin ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } else {
      return '${dt.day}/${dt.month}/${dt.year}';
    }
  }
}
