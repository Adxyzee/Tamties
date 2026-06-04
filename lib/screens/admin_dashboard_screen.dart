import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/community_service.dart';
import '../services/plant_service.dart';
import '../models/user.dart';
import '../models/scan_quota.dart';
import '../models/community.dart';
import 'affiliate_product_screen.dart';
import 'community/admin_panel_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final CommunityService _service = CommunityService();
  final PlantService _plantService = PlantService();

  int _totalUsers = 0;
  int _totalCommunities = 0;
  int _pendingRequests = 0;
  int _totalCoins = 0;
  bool _loadingStats = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadStats();
  }

  Future<void> _loadStats() async {
    final users = await _service.getTotalUsers();
    final comms = await _service.getTotalCommunities();
    final pending = await _service.getPendingRequestCount();
    final plantStats = await _plantService.getPlantStatistics();
    if (mounted) {
      setState(() {
        _totalUsers = users;
        _totalCommunities = comms;
        _pendingRequests = pending;
        _totalCoins = plantStats['totalCoins'] ?? 0;
        _loadingStats = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B5E20),
        foregroundColor: Colors.white,
        title: const Text('Dashboard Admin', style: TextStyle(fontWeight: FontWeight.bold)),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Overview', icon: Icon(Icons.dashboard, size: 18)),
            Tab(text: 'API Info', icon: Icon(Icons.api, size: 18)),
            Tab(text: 'Scan Kuota', icon: Icon(Icons.qr_code_scanner, size: 18)),
            Tab(text: 'Komunitas', icon: Icon(Icons.groups, size: 18)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _OverviewTab(
            totalUsers: _totalUsers,
            totalCommunities: _totalCommunities,
            pendingRequests: _pendingRequests,
            totalCoins: _totalCoins,
            loading: _loadingStats,
            service: _service,
          ),
          _ApiInfoTab(service: _service),
          _ScanQuotaTab(service: _service),
          _CommunitiesTab(service: _service),
        ],
      ),
    );
  }
}

// ── TAB 1: OVERVIEW ──────────────────────────────────────────────────────────
class _OverviewTab extends StatelessWidget {
  final int totalUsers;
  final int totalCommunities;
  final int pendingRequests;
  final int totalCoins;
  final bool loading;
  final CommunityService service;

  const _OverviewTab({
    required this.totalUsers,
    required this.totalCommunities,
    required this.pendingRequests,
    required this.totalCoins,
    required this.loading,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)));
    }

    return RefreshIndicator(
      onRefresh: () async {},
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Stats Cards Row
          Row(
            children: [
              _StatCard(
                title: 'Total User',
                value: '$totalUsers',
                icon: Icons.people,
                color: Colors.blue,
              ),
              const SizedBox(width: 12),
              _StatCard(
                title: 'Komunitas',
                value: '$totalCommunities',
                icon: Icons.groups,
                color: const Color(0xFF2E7D32),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _StatCard(
                title: 'Permintaan Baru',
                value: '$pendingRequests',
                icon: Icons.mail,
                color: Colors.orange,
              ),
              const SizedBox(width: 12),
              _StatCard(
                title: 'Total Koin User',
                value: '$totalCoins',
                icon: Icons.monetization_on,
                color: Colors.amber,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Quick Actions
          const Text(
            'Aksi Cepat',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _QuickActionCard(
            icon: Icons.admin_panel_settings,
            title: 'Kelola Permintaan Komunitas',
            subtitle: '$pendingRequests permintaan menunggu',
            color: Colors.orange,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AdminPanelScreen(service: service),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          _QuickActionCard(
            icon: Icons.qr_code_scanner,
            title: 'Kelola Akses Scan',
            subtitle: 'Atur kuota scan per user',
            color: Colors.purple,
            onTap: () {
              // Switch to Scan Quota tab
              final dashboard = context.findAncestorStateOfType<_AdminDashboardScreenState>();
              dashboard?._tabController.animateTo(2);
            },
          ),
          const SizedBox(height: 10),
          _QuickActionCard(
            icon: Icons.shopping_bag,
            title: 'Produk Affiliate',
            subtitle: 'Kelola link produk komunitas',
            color: Colors.teal,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AffiliateProductScreen(
                    communityId: 'all',
                    communityName: 'Semua Komunitas',
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          _QuickActionCard(
            icon: Icons.people,
            title: 'Kelola User',
            subtitle: 'Lihat dan atur role user',
            color: Colors.blue,
            onTap: () {
              Navigator.pushNamed(context, '/users');
            },
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(title, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
          ],
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }
}

// ── TAB 2: API INFO ──────────────────────────────────────────────────────────
class _ApiInfoTab extends StatelessWidget {
  final CommunityService service;
  const _ApiInfoTab({required this.service});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ApiUsage>>(
      stream: service.getApiUsageToday(),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)));
        }

        final apiUsages = snap.data ?? [];

        // Default API info jika belum ada data
        final defaultApis = [
          ApiUsage(service: 'plantnet', dailyLimit: 500, date: DateTime.now(), updatedAt: DateTime.now()),
          ApiUsage(service: 'gemini', dailyLimit: 1500, date: DateTime.now(), updatedAt: DateTime.now()),
          ApiUsage(service: 'perenual', dailyLimit: 200, date: DateTime.now(), updatedAt: DateTime.now()),
        ];

        // Merge dengan data real
        final mergedApis = <String, ApiUsage>{};
        for (final api in defaultApis) {
          mergedApis[api.service] = api;
        }
        for (final api in apiUsages) {
          mergedApis[api.service] = ApiUsage(
            service: api.service,
            dailyLimit: api.dailyLimit > 0 ? api.dailyLimit : (mergedApis[api.service]?.dailyLimit ?? 0),
            usedToday: api.usedToday,
            date: api.date,
            updatedAt: api.updatedAt,
          );
        }

        final apis = mergedApis.values.toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Penggunaan API Hari Ini',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Sisa kuota API setiap layanan',
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            ...apis.map((api) => _ApiUsageCard(api: api)),
          ],
        );
      },
    );
  }
}

class _ApiUsageCard extends StatelessWidget {
  final ApiUsage api;
  const _ApiUsageCard({required this.api});

  Color _getServiceColor() {
    switch (api.service) {
      case 'plantnet': return Colors.green;
      case 'gemini': return Colors.blue;
      case 'perenual': return Colors.teal;
      default: return Colors.grey;
    }
  }

  String _getServiceName() {
    switch (api.service) {
      case 'plantnet': return 'PlantNet (Identifikasi Tanaman)';
      case 'gemini': return 'Gemini AI (Analisis)';
      case 'perenual': return 'Perenual (Data Tanaman)';
      default: return api.service.toUpperCase();
    }
  }

  IconData _getServiceIcon() {
    switch (api.service) {
      case 'plantnet': return Icons.local_florist;
      case 'gemini': return Icons.auto_awesome;
      case 'perenual': return Icons.eco;
      default: return Icons.api;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getServiceColor();
    final remaining = api.dailyLimit - api.usedToday;
    final percent = api.usagePercent.clamp(0.0, 1.0);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(_getServiceIcon(), color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _getServiceName(),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: percent,
                minHeight: 8,
                backgroundColor: Colors.grey[200],
                color: percent > 0.8 ? Colors.red : color,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Terpakai: ${api.usedToday}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                Text(
                  'Sisa: $remaining / ${api.dailyLimit}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: remaining < 50 ? Colors.red : Colors.grey[700],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── TAB 3: SCAN QUOTA MANAGEMENT ─────────────────────────────────────────────
class _ScanQuotaTab extends StatelessWidget {
  final CommunityService service;
  const _ScanQuotaTab({required this.service});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AppUser>>(
      stream: service.getAllUsers(),
      builder: (ctx, userSnap) {
        if (userSnap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)));
        }

        final users = userSnap.data ?? [];
        final regularUsers = users.where((u) => u.role != UserRole.admin).toList();

        if (regularUsers.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.people_outline, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text('Belum ada user terdaftar', style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }

        return StreamBuilder<List<ScanQuota>>(
          stream: service.getAllScanQuotas(),
          builder: (ctx2, qSnap) {
            final quotas = qSnap.data ?? [];
            final quotaMap = {for (final q in quotas) q.userId: q};

            return Column(
              children: [
                // Summary header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  color: Colors.white,
                  child: Row(
                    children: [
                      Icon(Icons.qr_code_scanner, color: const Color(0xFF2E7D32)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${regularUsers.length} user · ${quotas.where((q) => q.scanEnabled).length} dengan akses scan',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                // User list
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: regularUsers.length,
                    itemBuilder: (ctx, i) {
                      final user = regularUsers[i];
                      final quota = quotaMap[user.id];
                      return _UserScanCard(
                        user: user,
                        quota: quota,
                        service: service,
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _UserScanCard extends StatelessWidget {
  final AppUser user;
  final ScanQuota? quota;
  final CommunityService service;

  const _UserScanCard({
    required this.user,
    this.quota,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    final hasAccess = quota?.scanEnabled ?? false;
    final totalQuota = quota?.totalQuota ?? 0;
    final usedQuota = quota?.usedQuota ?? 0;
    final remaining = totalQuota - usedQuota;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            // Row 1: User info + status badge
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: hasAccess
                      ? const Color(0xFF2E7D32).withOpacity(0.15)
                      : Colors.grey.withOpacity(0.15),
                  child: Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: hasAccess ? const Color(0xFF2E7D32) : Colors.grey,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '@${user.username}',
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                ),
                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: hasAccess
                        ? const Color(0xFF2E7D32).withOpacity(0.1)
                        : Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    hasAccess ? 'Aktif' : 'Nonaktif',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: hasAccess ? const Color(0xFF2E7D32) : Colors.grey,
                    ),
                  ),
                ),
              ],
            ),
            // Row 2: Quota info (if has access)
            if (hasAccess && quota != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: quota!.usagePercent.clamp(0.0, 1.0),
                        minHeight: 5,
                        backgroundColor: Colors.grey[300],
                        color: quota!.usagePercent > 0.8 ? Colors.red : const Color(0xFF2E7D32),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Terpakai: $usedQuota',
                          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                        ),
                        Text(
                          'Sisa: $remaining / $totalQuota',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: remaining < 3 ? Colors.red : Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showQuotaDialog(context, isEdit: true),
                      icon: const Icon(Icons.edit, size: 14),
                      label: const Text('Atur Kuota', style: TextStyle(fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF2E7D32),
                        side: const BorderSide(color: Color(0xFF2E7D32)),
                        padding: const EdgeInsets.symmetric(vertical: 6),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await service.resetScanQuota(user.id);
                      },
                      icon: const Icon(Icons.refresh, size: 14),
                      label: const Text('Reset', style: TextStyle(fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.orange,
                        side: const BorderSide(color: Colors.orange),
                        padding: const EdgeInsets.symmetric(vertical: 6),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await service.toggleScanAccess(user.id, false);
                      },
                      icon: const Icon(Icons.block, size: 14),
                      label: const Text('Nonaktif', style: TextStyle(fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 6),
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              // User belum punya akses - tombol berikan kuota
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _showQuotaDialog(context, isEdit: false),
                  icon: const Icon(Icons.add_circle_outline, size: 16),
                  label: const Text('Berikan Kuota Scan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showQuotaDialog(BuildContext context, {required bool isEdit}) {
    final quotaCtrl = TextEditingController(text: (quota?.totalQuota ?? 10).toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              isEdit ? Icons.edit : Icons.add_circle,
              color: const Color(0xFF2E7D32),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isEdit ? 'Atur Kuota - ${user.name}' : 'Berikan Kuota - ${user.name}',
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isEdit
                  ? 'Ubah jumlah kuota scan untuk ${user.name}'
                  : 'Tentukan berapa kali ${user.name} boleh menggunakan fitur scan tanaman.',
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: quotaCtrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Jumlah Kuota Scan',
                hintText: 'Contoh: 10',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                prefixIcon: const Icon(Icons.qr_code_scanner),
                suffixText: 'kali',
              ),
            ),
            const SizedBox(height: 12),
            // Quick preset buttons
            Wrap(
              spacing: 8,
              children: [5, 10, 20, 50, 100].map((val) => ChoiceChip(
                label: Text('$val'),
                selected: quotaCtrl.text == val.toString(),
                onSelected: (_) {
                  quotaCtrl.text = val.toString();
                },
                selectedColor: const Color(0xFF2E7D32).withOpacity(0.15),
              )).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final totalQuota = int.tryParse(quotaCtrl.text) ?? 10;
              if (totalQuota <= 0) return;

              final success = await service.setScanQuota(
                userId: user.id,
                totalQuota: totalQuota,
                scanEnabled: true,
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(success
                          ? 'Kuota $totalQuota scan diatur untuk ${user.name}'
                          : 'Gagal mengatur kuota'),
                      backgroundColor: success ? const Color(0xFF2E7D32) : Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
            ),
            child: Text(isEdit ? 'Simpan' : 'Aktifkan'),
          ),
        ],
      ),
    );
  }
}

// ── TAB 4: COMMUNITIES ───────────────────────────────────────────────────────
class _CommunitiesTab extends StatelessWidget {
  final CommunityService service;
  const _CommunitiesTab({required this.service});

  void _showDeleteDialog(BuildContext context, Community community) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning, color: Colors.red),
            const SizedBox(width: 12),
            Expanded(child: Text('Hapus Komunitas')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Apakah Anda yakin ingin menghapus komunitas "${community.name}"?'),
            const SizedBox(height: 12),
            const Text(
              'Tindakan ini akan menghapus:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('• Komunitas dan semua data'),
            const Text('• Semua channel dan pesan'),
            const Text('• Semua produk affiliate'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Tindakan ini tidak dapat dibatalkan!',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await service.deleteCommunity(community.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success 
                          ? 'Komunitas "${community.name}" berhasil dihapus'
                          : 'Gagal menghapus komunitas',
                    ),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Community>>(
      stream: service.getApprovedCommunities(),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)));
        }

        final communities = snap.data ?? [];
        if (communities.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.groups, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text('Belum ada komunitas terdaftar', style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: communities.length,
          itemBuilder: (ctx, i) {
            final c = communities[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AffiliateProductScreen(
                        communityId: c.id,
                        communityName: c.name,
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2E7D32).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(c.iconEmoji, style: const TextStyle(fontSize: 24)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            const SizedBox(height: 4),
                            Text(
                              '${c.memberIds.length} anggota · Dibuat oleh ${c.createdByName}',
                              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              c.description,
                              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Aktif',
                              style: TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.bold, fontSize: 11),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.shopping_bag_outlined, size: 16, color: Colors.grey),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => _showDeleteDialog(context, c),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
