import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../models/user.dart';
import '../core/utils/app_navigation.dart';

class MainScaffold extends StatelessWidget {
  final Widget body;
  final bool showBackButton;
  final Widget? floatingActionButton;
  final Color backgroundColor;
  final List<Widget>? actions;

  const MainScaffold({
    super.key,
    required this.body,
    this.showBackButton = false,
    this.floatingActionButton,
    this.backgroundColor = const Color(0xFFF5F5F5),
    this.actions,
  });

  void _showProfileSheet(BuildContext context, AppUser? user, AuthService authService) {
    if (user == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProfileSheet(user: user, authService: authService),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final user = authService.currentUser;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 1,
        shadowColor: Colors.black12,
        titleSpacing: 16,
        leading: showBackButton 
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () => Navigator.of(context).pop(),
              ) 
            : null,
        title: Image.asset(
          'assets/images/icons/logo tamties.png',
          height: 48,
          errorBuilder: (_, __, ___) => ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Color(0xFF2E7D32), Color(0xFF66BB6A)],
            ).createShader(bounds),
            child: const Text(
              'Tamties',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ),
        actions: [
          if (actions != null) ...actions!,
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: GestureDetector(
              onTap: () => _showProfileSheet(context, user, authService),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: const Color(0xFFE8F5E9),
                child: user != null
                    ? Text(
                        user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                        style: const TextStyle(
                          color: Color(0xFF2E7D32),
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      )
                    : const Icon(Icons.person, color: Color(0xFF2E7D32), size: 20),
              ),
            ),
          ),
        ],
      ),
      body: body,
      floatingActionButton: floatingActionButton,
      // Custom Bottom Navigation Bar
      bottomNavigationBar: Container(
        height: 70,
        decoration: const BoxDecoration(
          color: Color(0xFF64DD17), // Solid green bar at the bottom
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 10,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            // The floating scan button
            Positioned(
              top: -30,
              child: GestureDetector(
                onTap: () {
                  // Navigate to Scan
                  AppNavigation.navigateWithLoading(context, '/scan');
                },
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF64DD17), width: 6),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/icons/Gemini_Generated_Image_k1rgclk1rgclk1rg.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.eco, // Fallback plant icon
                        color: Color(0xFF64DD17),
                        size: 40,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── PROFILE SHEET (Dipindahkan dari home_screen.dart) ───────────────────────
class _ProfileSheet extends StatelessWidget {
  final AppUser user;
  final AuthService authService;

  const _ProfileSheet({required this.user, required this.authService});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          CircleAvatar(
            radius: 40,
            backgroundColor: const Color(0xFF2E7D32),
            child: Text(
              user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            user.name,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            user.username,
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: user.role == UserRole.admin
                  ? const Color(0xFFFFF3E0)
                  : const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: user.role == UserRole.admin
                    ? Colors.orange
                    : const Color(0xFF2E7D32),
              ),
            ),
            child: Text(
              user.role == UserRole.admin ? '👑 Admin' : '🌱 User',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: user.role == UserRole.admin
                    ? Colors.orange[800]
                    : const Color(0xFF2E7D32),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Divider(color: Colors.grey[200]),
          const SizedBox(height: 8),
          _InfoRow(
            icon: Icons.calendar_today_outlined,
            label: 'Bergabung',
            value: _formatDate(user.createdAt),
          ),
          _InfoRow(
            icon: Icons.login_outlined,
            label: 'Login Terakhir',
            value: _formatDate(user.lastLoginAt),
          ),
          const SizedBox(height: 16),
          Divider(color: Colors.grey[200]),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.settings,
                  color: Color(0xFF2E7D32), size: 22),
            ),
            title: const Text('Pengaturan',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            trailing: const Icon(Icons.chevron_right, color: Colors.black38),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/accessibility');
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.logout, color: Colors.red, size: 22),
            ),
            title: const Text('Keluar',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: Colors.red)),
            onTap: () async {
              Navigator.pop(context);
              await authService.signOut();
              if (context.mounted) {
                Navigator.of(context).pushReplacementNamed('/splash');
              }
            },
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey[500]),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(fontSize: 14, color: Colors.grey[600])),
          const Spacer(),
          Text(value,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87)),
        ],
      ),
    );
  }
}
