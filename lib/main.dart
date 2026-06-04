import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'providers/educational_video_provider.dart';
import 'services/auth_service.dart';
import 'services/alarm_service.dart';
import 'services/rate_limiter.dart';
import 'providers/affiliate_provider.dart';
import 'core/voice/voice_assistant.dart';
import 'services/accessibility_tts_service.dart';
import 'core/theme/theme_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/home_wrapper_screen.dart';
import 'screens/scan_screen.dart';
import 'screens/alarm_screen.dart';
import 'screens/achievement_screen.dart';
import 'screens/video_list_screen.dart';
import 'screens/accessibility_settings_screen.dart';
import 'screens/account_security_screen.dart';
import 'screens/chat_settings_screen.dart';
import 'screens/notification_settings_screen.dart';
import 'screens/admin_home_screen.dart';
import 'screens/user_management_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/marketplace_screen.dart';
import 'screens/community/community_list_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await VoiceAssistant().init();
  await AlarmService().initialize();
  await RateLimiter().initialize();
  await AccessibilityTtsService().init();

  runApp(const TamtiesApp());
}

class TamtiesApp extends StatefulWidget {
  const TamtiesApp({super.key});

  @override
  State<TamtiesApp> createState() => _TamtiesAppState();
}

class _TamtiesAppState extends State<TamtiesApp> {
  @override
  void initState() {
    super.initState();
    VoiceAssistant().speakWelcome();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => EducationalVideoProvider()),
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => AffiliateProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            title: 'Tamties',
            debugShowCheckedModeBanner: false,
            theme: themeProvider.currentTheme,
            initialRoute: '/splash',
            routes: {
              '/splash': (context) => const SplashScreen(),
              '/login': (context) => const LoginScreen(),
              '/register': (context) => const RegisterScreen(),
              '/': (context) => const HomeWrapperScreen(),
              '/home': (context) => const HomeWrapperScreen(),
              '/scan': (context) => const ScanScreen(),
              '/alarm': (context) => const AlarmScreen(),
              '/achievements': (context) => const AchievementScreen(),
              '/videos': (context) => const VideoListScreen(),
              '/accessibility': (context) =>
                  const AccessibilitySettingsScreen(),
              '/account-security': (context) => const AccountSecurityScreen(),
              '/chat-settings': (context) => const ChatSettingsScreen(),
              '/notification-settings': (context) => const NotificationSettingsScreen(),
              '/admin': (context) => const AdminHomeScreen(),
              '/admin-dashboard': (context) => const AdminDashboardScreen(),
              '/users': (context) => const UserManagementScreen(),
              '/community': (context) => const CommunityListScreen(),
              '/marketplace': (context) => const MarketplaceScreen(),
            },
          );
        },
      ),
    );
  }
}
