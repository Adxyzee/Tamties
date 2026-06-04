import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../models/user.dart';
import '../core/theme/accessibility_theme.dart';
import '../core/accessibility/accessibility_helper.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final AccessibilityHelper _accessibilityHelper = AccessibilityHelper();
  List<AppUser> _users = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initializeVoice();
    _loadUsers();
  }

  Future<void> _initializeVoice() async {
    await _accessibilityHelper.initialize();
    await _accessibilityHelper.speak('Halaman manajemen pengguna. Menampilkan semua pengguna terdaftar');
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
    });

    final authService = context.read<AuthService>();
    final users = await authService.getAllUsers();

    if (mounted) {
      setState(() {
        _users = users;
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleUserRole(AppUser user) async {
    final authService = context.read<AuthService>();
    final newRole = user.role == UserRole.admin ? UserRole.user : UserRole.admin;
    
    final success = await authService.updateUserRole(user.id, newRole);
    
    if (success) {
      await _accessibilityHelper.speak('Role ${user.name} berhasil diubah menjadi ${newRole.name}');
      _loadUsers(); // Refresh list
    } else {
      await _accessibilityHelper.speak('Gagal mengubah role pengguna');
    }
  }

  void _showUserDetails(AppUser user) {
    _accessibilityHelper.speak('Menampilkan detail pengguna ${user.name}');
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Detail Pengguna: ${user.name}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ID: ${user.id}'),
              const SizedBox(height: 8),
              Text('Username: ${user.username}'),
              const SizedBox(height: 8),
              Text('Role: ${user.role.name.toUpperCase()}'),
              const SizedBox(height: 8),
              Text('Aksesibilitas: ${user.accessibilityLevel.displayName}'),
              const SizedBox(height: 8),
              Text('Mode Lansia: ${user.isElderlyMode ? "Ya" : "Tidak"}'),
              const SizedBox(height: 8),
              Text('Mode Anak: ${user.isChildMode ? "Ya" : "Tidak"}'),
              const SizedBox(height: 8),
              Text('Voice Enabled: ${user.voiceEnabled ? "Ya" : "Tidak"}'),
              const SizedBox(height: 8),
              Text('Playback Speed: ${user.playbackSpeed}x'),
              const SizedBox(height: 8),
              Text('Dibuat: ${user.createdAt.toString().split('.')[0]}'),
              const SizedBox(height: 8),
              Text('Login Terakhir: ${user.lastLoginAt.toString().split('.')[0]}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Tutup'),
          ),
          if (user.id != context.read<AuthService>().currentUser?.id)
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _toggleUserRole(user);
              },
              child: Text('Ubah Role ke ${user.role == UserRole.admin ? "User" : "Admin"}'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final currentUser = authService.currentUser;
    
    // Get font size based on accessibility level
    double getFontSize() {
      if (currentUser?.accessibilityLevel == AccessibilityLevel.high) {
        return 22.0;
      } else if (currentUser?.isElderlyMode == true) {
        return 26.0;
      } else {
        return 18.0;
      }
    }

    return Scaffold(
      backgroundColor: AccessibilityTheme.highContrastTheme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.red[600],
        title: Text(
          'Manajemen Pengguna',
          style: TextStyle(
            fontSize: getFontSize(),
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadUsers,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _users.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Belum ada pengguna terdaftar',
                        style: TextStyle(
                          fontSize: getFontSize(),
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadUsers,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _users.length,
                    itemBuilder: (context, index) {
                      final user = _users[index];
                      return _UserCard(
                        user: user,
                        isCurrentUser: user.id == currentUser?.id,
                        onTap: () => _showUserDetails(user),
                        onToggleRole: () => _toggleUserRole(user),
                        fontSize: getFontSize() - 2,
                      );
                    },
                  ),
                ),
    );
  }

  @override
  void dispose() {
    _accessibilityHelper.stopListening();
    super.dispose();
  }
}

class _UserCard extends StatelessWidget {
  final AppUser user;
  final bool isCurrentUser;
  final VoidCallback onTap;
  final VoidCallback onToggleRole;
  final double fontSize;

  const _UserCard({
    required this.user,
    required this.isCurrentUser,
    required this.onTap,
    required this.onToggleRole,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 24,
                backgroundColor: user.role == UserRole.admin 
                    ? Colors.red[600] 
                    : Colors.blue[600],
                child: Text(
                  user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              
              // User Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          user.name,
                          style: TextStyle(
                            fontSize: fontSize,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        if (isCurrentUser)
                          Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.green[100],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Anda',
                              style: TextStyle(
                                fontSize: fontSize - 4,
                                color: Colors.green[800],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.username,
                      style: TextStyle(
                        fontSize: fontSize - 2,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: user.role == UserRole.admin 
                                ? Colors.red[100] 
                                : Colors.blue[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            user.role.name.toUpperCase(),
                            style: TextStyle(
                              fontSize: fontSize - 4,
                              color: user.role == UserRole.admin 
                                  ? Colors.red[800] 
                                  : Colors.blue[800],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          user.accessibilityLevel.displayName,
                          style: TextStyle(
                            fontSize: fontSize - 4,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // Action Button
              if (!isCurrentUser)
                IconButton(
                  icon: Icon(
                    user.role == UserRole.admin ? Icons.admin_panel_settings : Icons.person,
                    color: user.role == UserRole.admin ? Colors.red : Colors.blue,
                  ),
                  onPressed: onToggleRole,
                  tooltip: 'Ubah Role',
                ),
            ],
          ),
        ),
      ),
    );
  }
}
