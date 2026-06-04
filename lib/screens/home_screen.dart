import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../models/user.dart';
import 'alarm_screen.dart';
import 'scan_screen.dart';
import 'video_list_screen.dart';
import 'my_video_channel_screen.dart';
import 'community/community_list_screen.dart';
import 'plant_screen.dart';
import '../core/utils/app_navigation.dart';
import '../widgets/voice_mascot_widget.dart';
import '../widgets/main_scaffold.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;

  // Main Features — 2 item
  static const _mainFeatures = [
    _FeatureItem(
      title: 'Community',
      assetIcon: 'assets/images/icons/IMG-20260409-WA0022.png',
      route: '/community',
    ),
    _FeatureItem(
      title: 'Edu Video',
      assetIcon: 'assets/images/icons/IMG-20260409-WA0018.png',
      route: '/videos',
    ),
  ];

  // Personal Features — 2 item
  static const _personalFeatures = [
    _FeatureItem(
      title: 'Alarm',
      assetIcon: 'assets/images/icons/jam.png',
      route: '/alarm',
    ),
    _FeatureItem(
      title: 'My Video Channel',
      assetIcon: 'assets/images/icons/IMG-20260409-WA0021.png',
      route: '/my-channel',
    ),
  ];

  void _onFeatureTap(_FeatureItem item) {
    switch (item.route) {
      case '/alarm':
        AppNavigation.navigateWithLoading(context, '/alarm');
        break;
      case '/community':
        AppNavigation.navigateWithLoading(context, '/community');
        break;
      case '/scan':
        AppNavigation.navigateWithLoading(context, '/scan');
        break;
      case '/videos':
        AppNavigation.navigateWithLoading(context, '/videos');
        break;
      case '/my-channel':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const MyVideoChannelScreen()),
        );
        break;
      default:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${item.title} segera hadir!'),
            backgroundColor: const Color(0xFF2E7D32),
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
    }
  }

  void _handleVoiceCommand(String action, String label) {
    switch (action) {
      case 'home':
        setState(() => _selectedTab = 0);
        break;
      case 'community':
        AppNavigation.navigateWithLoading(context, '/community');
        break;
      case 'products':
        AppNavigation.navigateWithLoading(context, '/affiliate');
        break;
      case 'video':
        AppNavigation.navigateWithLoading(context, '/videos');
        break;
      case 'scan':
        AppNavigation.navigateWithLoading(context, '/scan');
        break;
      case 'alarm':
        AppNavigation.navigateWithLoading(context, '/alarm');
        break;
      case 'plant':
        Navigator.push(context,
            MaterialPageRoute(builder: (context) => const PlantScreen()));
        break;
      case 'achievement':
        AppNavigation.navigateWithLoading(context, '/achievement');
        break;
      case 'accessibility':
        Navigator.pushNamed(context, '/accessibility');
        break;
      case 'logout':
        final authService = context.read<AuthService>();
        authService.signOut().then((_) {
          if (mounted) Navigator.of(context).pushReplacementNamed('/splash');
        });
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainScaffold(
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Banner tantangan harian
                _DailyChallengeBanner(),
                const SizedBox(height: 20),

                // ── Our Main Features (2 item) ──
                _FeatureSection(
                  label: 'Our Main Features',
                  items: _mainFeatures,
                  onTap: _onFeatureTap,
                ),
                const SizedBox(height: 16),

                // ── Our Personal Features (2 item) ──
                _FeatureSection(
                  label: 'Our Personal Features',
                  items: _personalFeatures,
                  onTap: _onFeatureTap,
                ),
              ],
            ),
          ),
          VoiceMascotWidget(onCommand: _handleVoiceCommand),
        ],
      ),
    );
  }
}

// ── SECTION WIDGET (label + 2 kartu) ─────────────────────────────────────────
class _FeatureSection extends StatelessWidget {
  final String label;
  final List<_FeatureItem> items;
  final void Function(_FeatureItem) onTap;

  const _FeatureSection({
    required this.label,
    required this.items,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black45,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: items
                .map((f) => Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: items.indexOf(f) == 0 ? 0 : 8,
                          right: items.indexOf(f) == items.length - 1 ? 0 : 8,
                        ),
                        child: _FeatureCard(
                          item: f,
                          onTap: () => onTap(f),
                        ),
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}

// ── DAILY CHALLENGE BANNER ────────────────────────────────────────────────────
class _DailyChallengeBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (context) => const PlantScreen())),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2E7D32), Color(0xFF66BB6A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2E7D32).withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tantangan Harian',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Siram Tanaman',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.5)),
                    ),
                    child: const Text(
                      '+20 Poin',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            Image.asset(
              'assets/images/icons/widget siram tanaman.png',
              width: 120,
              height: 120,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Text(
                '🪴',
                style: TextStyle(fontSize: 64),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── FEATURE CARD ──────────────────────────────────────────────────────────────
class _FeatureCard extends StatelessWidget {
  final _FeatureItem item;
  final VoidCallback onTap;

  const _FeatureCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 110,
        decoration: BoxDecoration(
          color: const Color(0xFFF8F8F8),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(14),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  item.assetIcon,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.apps,
                    size: 30,
                    color: Color(0xFF2E7D32),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              item.title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ── DATA CLASSES ──────────────────────────────────────────────────────────────
class _FeatureItem {
  final String title;
  final String assetIcon;
  final String? route;

  const _FeatureItem({
    required this.title,
    required this.assetIcon,
    required this.route,
  });
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: selected ? const Color(0xFF2E7D32) : Colors.black38,
            size: 24,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: selected ? const Color(0xFF2E7D32) : Colors.black38,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
