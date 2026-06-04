import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import '../services/accessibility_tts_service.dart';

class AccessibilitySettingsScreen extends StatefulWidget {
  const AccessibilitySettingsScreen({super.key});

  @override
  State<AccessibilitySettingsScreen> createState() => _AccessibilitySettingsScreenState();
}

class _AccessibilitySettingsScreenState extends State<AccessibilitySettingsScreen> {
  bool _ttsEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadTtsSetting();
  }

  Future<void> _loadTtsSetting() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _ttsEnabled = prefs.getBool('accessibility_tts_enabled') ?? true;
    });
  }

  Future<void> _toggleTts(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('accessibility_tts_enabled', value);
    AccessibilityTtsService().isTtsEnabled = value;
    setState(() {
      _ttsEnabled = value;
    });

    if (value) {
      AccessibilityTtsService().speak('Aksesibilitas suara diaktifkan');
    } else {
      AccessibilityTtsService().stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        shadowColor: Colors.black12,
        foregroundColor: Colors.black87,
        title: const Text(
          'Pengaturan',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          const SizedBox(height: 12),

          // Opsi TTS Switch
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                )
              ],
            ),
            child: SwitchListTile(
              secondary: const Icon(Icons.record_voice_over, color: Color(0xFF2E7D32)),
              title: const Text(
                'Aksesibilitas Suara (TTS)',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
              ),
              subtitle: const Text(
                'Membacakan pesan dan info aplikasi secara bersuara',
                style: TextStyle(fontSize: 12),
              ),
              value: _ttsEnabled,
              onChanged: _toggleTts,
              activeColor: const Color(0xFF2E7D32),
            ),
          ),

          const SizedBox(height: 8),

          _SettingsTile(
            icon: Icons.manage_accounts_outlined,
            label: 'Keamanan & Akun',
            iconColor: Colors.black87,
            onTap: () => Navigator.pushNamed(context, '/account-security'),
          ),
          _SettingsTile(
            icon: Icons.chat_bubble_outline,
            label: 'Pengaturan Chat',
            iconColor: Colors.black87,
            onTap: () => Navigator.pushNamed(context, '/chat-settings'),
          ),
          _SettingsTile(
            icon: Icons.notifications_outlined,
            label: 'Pengaturan Notifikasi',
            iconColor: Colors.black87,
            onTap: () => Navigator.pushNamed(context, '/notification-settings'),
          ),
          _SettingsTile(
            icon: Icons.chat_outlined,
            label: 'Bahasa / Language',
            iconColor: Colors.black87,
            onTap: () => _showComingSoon(context, 'Bahasa / Language'),
          ),
          _SettingsTile(
            icon: Icons.help_outline_outlined,
            label: 'Pusat Bantuan',
            iconColor: Colors.black87,
            onTap: () => _showHelpCenter(context),
          ),
          _SettingsTile(
            icon: Icons.logout,
            label: 'Log Out',
            iconColor: Colors.red,
            onTap: () => _confirmLogout(context),
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Log Out'),
        content: const Text('Yakin ingin keluar dari akun?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              if (context.mounted) {
                Navigator.of(context).pushReplacementNamed('/splash');
              }
              await context.read<AuthService>().signOut();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
  }

  void _showHelpCenter(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Pusat Bantuan'),
        content: const Text(
          'Butuh bantuan dalam menggunakan aplikasi Tamties?\n\n'
          'Silakan hubungi tim dukungan kami melalui:\n'
          '📧 support@tamties.com\n'
          '📞 +62 812-3456-7890',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('$feature segera hadir!'),
      backgroundColor: const Color(0xFF2E7D32),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 26, color: iconColor),
            const SizedBox(width: 20),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.black38),
          ],
        ),
      ),
    );
  }
}
