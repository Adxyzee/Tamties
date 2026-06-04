import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatSettingsScreen extends StatefulWidget {
  const ChatSettingsScreen({super.key});

  @override
  State<ChatSettingsScreen> createState() => _ChatSettingsScreenState();
}

class _ChatSettingsScreenState extends State<ChatSettingsScreen> {
  bool _enterToSend = true;
  bool _showReadReceipt = true;
  bool _showOnlineStatus = true;
  bool _mediaAutoDownload = false;
  String _fontSize = 'Sedang';

  static const _fontSizes = ['Kecil', 'Sedang', 'Besar'];

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _enterToSend = prefs.getBool('chat_enter_send') ?? true;
      _showReadReceipt = prefs.getBool('chat_read_receipt') ?? true;
      _showOnlineStatus = prefs.getBool('chat_online_status') ?? true;
      _mediaAutoDownload = prefs.getBool('chat_auto_download') ?? false;
      _fontSize = prefs.getString('chat_font_size') ?? 'Sedang';
    });
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('chat_enter_send', _enterToSend);
    await prefs.setBool('chat_read_receipt', _showReadReceipt);
    await prefs.setBool('chat_online_status', _showOnlineStatus);
    await prefs.setBool('chat_auto_download', _mediaAutoDownload);
    await prefs.setString('chat_font_size', _fontSize);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Pengaturan chat disimpan'),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        foregroundColor: Colors.black87,
        title: const Text('Pengaturan Chat',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        actions: [
          TextButton(
            onPressed: _savePrefs,
            child: const Text('Simpan',
                style: TextStyle(
                    color: Color(0xFF2E7D32), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Pesan ────────────────────────────────────────────────────
          _SectionCard(
            title: 'Pesan',
            children: [
              _SwitchTile(
                icon: Icons.keyboard_return,
                label: 'Enter untuk Kirim',
                subtitle: 'Tekan Enter untuk mengirim pesan',
                value: _enterToSend,
                onChanged: (v) => setState(() => _enterToSend = v),
              ),
              _SwitchTile(
                icon: Icons.done_all,
                label: 'Tanda Baca Pesan',
                subtitle: 'Tampilkan tanda pesan sudah dibaca',
                value: _showReadReceipt,
                onChanged: (v) => setState(() => _showReadReceipt = v),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── Privasi ───────────────────────────────────────────────────
          _SectionCard(
            title: 'Privasi',
            children: [
              _SwitchTile(
                icon: Icons.circle,
                label: 'Tampilkan Status Online',
                subtitle: 'Orang lain bisa melihat kamu online',
                value: _showOnlineStatus,
                onChanged: (v) => setState(() => _showOnlineStatus = v),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── Media ────────────────────────────────────────────────────
          _SectionCard(
            title: 'Media',
            children: [
              _SwitchTile(
                icon: Icons.download_outlined,
                label: 'Unduh Otomatis',
                subtitle: 'Unduh foto & video secara otomatis',
                value: _mediaAutoDownload,
                onChanged: (v) => setState(() => _mediaAutoDownload = v),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── Tampilan ──────────────────────────────────────────────────
          _SectionCard(
            title: 'Tampilan',
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    const Icon(Icons.text_fields,
                        size: 22, color: Colors.black54),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Text('Ukuran Font',
                          style: TextStyle(
                              fontSize: 15, color: Colors.black87)),
                    ),
                    DropdownButton<String>(
                      value: _fontSize,
                      underline: const SizedBox(),
                      items: _fontSizes
                          .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text(s,
                                    style: const TextStyle(fontSize: 14)),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _fontSize = v);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Shared widgets ────────────────────────────────────────────────────────────
class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Text(title,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey.shade500,
                    letterSpacing: 0.5)),
          ),
          ...children.map((w) => Column(
                children: [
                  w,
                  if (w != children.last)
                    const Divider(height: 1, indent: 52),
                ],
              )),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      secondary: Icon(icon, size: 22, color: Colors.black54),
      title: Text(label,
          style: const TextStyle(fontSize: 15, color: Colors.black87)),
      subtitle: Text(subtitle,
          style: const TextStyle(fontSize: 12, color: Colors.grey)),
      value: value,
      onChanged: onChanged,
      activeColor: const Color(0xFF2E7D32),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    );
  }
}
