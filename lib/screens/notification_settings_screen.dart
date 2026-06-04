import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool _wateringReminders = true;
  bool _chatNotifications = true;
  bool _marketNotifications = true;
  bool _soundEnabled = true;
  bool _vibrateEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _wateringReminders = prefs.getBool('notif_watering') ?? true;
      _chatNotifications = prefs.getBool('notif_chat') ?? true;
      _marketNotifications = prefs.getBool('notif_market') ?? true;
      _soundEnabled = prefs.getBool('notif_sound') ?? true;
      _vibrateEnabled = prefs.getBool('notif_vibrate') ?? true;
    });
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_watering', _wateringReminders);
    await prefs.setBool('notif_chat', _chatNotifications);
    await prefs.setBool('notif_market', _marketNotifications);
    await prefs.setBool('notif_sound', _soundEnabled);
    await prefs.setBool('notif_vibrate', _vibrateEnabled);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Pengaturan notifikasi disimpan'),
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
        title: const Text('Pengaturan Notifikasi',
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
          // ── Pengingat Perawatan ──────────────────────────────────────────
          _SectionCard(
            title: 'Perawatan Tanaman',
            children: [
              _SwitchTile(
                icon: Icons.water_drop_outlined,
                label: 'Pengingat Penyiraman',
                subtitle: 'Ingatkan saya untuk menyiram tanaman secara rutin',
                value: _wateringReminders,
                onChanged: (v) => setState(() => _wateringReminders = v),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── Fitur Sosial & Market ─────────────────────────────────────────
          _SectionCard(
            title: 'Sosial & Belanja',
            children: [
              _SwitchTile(
                icon: Icons.forum_outlined,
                label: 'Notifikasi Chat Komunitas',
                subtitle: 'Dapatkan pemberitahuan pesan baru di room komunitas',
                value: _chatNotifications,
                onChanged: (v) => setState(() => _chatNotifications = v),
              ),
              _SwitchTile(
                icon: Icons.storefront_outlined,
                label: 'Notifikasi Marketplace',
                subtitle: 'Dapatkan pemberitahuan promo & update produk',
                value: _marketNotifications,
                onChanged: (v) => setState(() => _marketNotifications = v),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── Preferensi Waspada ──────────────────────────────────────────
          _SectionCard(
            title: 'Preferensi Suara & Getar',
            children: [
              _SwitchTile(
                icon: Icons.volume_up_outlined,
                label: 'Suara Notifikasi',
                subtitle: 'Putar suara ketika notifikasi masuk',
                value: _soundEnabled,
                onChanged: (v) => setState(() => _soundEnabled = v),
              ),
              _SwitchTile(
                icon: Icons.vibration_outlined,
                label: 'Getaran',
                subtitle: 'Getarkan perangkat saat ada notifikasi',
                value: _vibrateEnabled,
                onChanged: (v) => setState(() => _vibrateEnabled = v),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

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
              color: Colors.black.withOpacity(0.04),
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
