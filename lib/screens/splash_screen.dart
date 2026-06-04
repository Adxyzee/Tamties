import 'package:flutter/material.dart';
import '../core/accessibility/accessibility_helper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../core/utils/app_navigation.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AccessibilityHelper _accessibilityHelper = AccessibilityHelper();
  bool _isListening = false;
  bool _isProcessing = false;
  String _statusMessage = 'Apakah Anda sudah memiliki akun?';

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    await _accessibilityHelper.initialize();
    
    // Check if user is already logged in
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() {
        _isProcessing = true;
        _statusMessage = 'Selamat datang kembali! Memuat data Anda...';
      });
      
      try {
        final authService = Provider.of<AuthService>(context, listen: false);
        // Force reload user data to ensure _currentUser is populated for features like Community
        await authService.reloadCurrentUser();
        
        if (mounted) {
          await _accessibilityHelper.speak(_statusMessage);
          await AppNavigation.navigateWithLoading(context, '/home', isReplacement: true);
          return;
        }
      } catch (e) {
        debugPrint('Splash auto-login error: $e');
      }
    }

    await Future.delayed(const Duration(milliseconds: 800));
    _startVoiceInteraction();
  }

  Future<void> _startVoiceInteraction() async {
    setState(() {
      _statusMessage =
          'Apakah Anda sudah memiliki akun? Katakan "saya punya akun" atau "buat akun baru"';
    });
    await _accessibilityHelper.speak(_statusMessage);
    await _startListening();
  }

  Future<void> _startListening() async {
    if (_isListening) return;
    setState(() => _isListening = true);

    final success = await _accessibilityHelper.startListening(
      onResult: (command) async => await _handleVoiceCommand(command),
      onError: (error) => _showError('Error: $error'),
    );

    if (!success) setState(() => _isListening = false);
  }

  Future<void> _handleVoiceCommand(String command) async {
    setState(() {
      _isProcessing = true;
      _isListening = false;
    });

    final cmd = command.toLowerCase().trim();

    if (_containsKeywords(
        cmd, ['saya punya akun', 'punya akun', 'sudah punya', 'login', 'masuk'])) {
      await _navigateToLogin();
    } else if (_containsKeywords(
        cmd, ['buat akun baru', 'buat akun', 'daftar', 'registrasi', 'baru'])) {
      await _navigateToRegister();
    } else if (_containsKeywords(cmd, ['ulangi', 'lagi', 'bantuan', 'help'])) {
      await _repeatQuestion();
    } else {
      await _showError(
          'Maaf, saya tidak mengerti. Silakan katakan "saya punya akun" atau "buat akun baru"');
    }
  }

  bool _containsKeywords(String command, List<String> keywords) =>
      keywords.any((k) => command.contains(k));

  Future<void> _navigateToLogin() async {
    setState(() => _statusMessage = 'Mengarahkan ke halaman login...');
    await _accessibilityHelper.speak(_statusMessage);
    if (mounted) {
      await AppNavigation.navigateWithLoading(context, '/login', isReplacement: true);
    }
  }

  Future<void> _navigateToRegister() async {
    setState(() => _statusMessage = 'Mengarahkan ke halaman registrasi...');
    await _accessibilityHelper.speak(_statusMessage);
    if (mounted) {
      await AppNavigation.navigateWithLoading(context, '/register', isReplacement: true);
    }
  }

  Future<void> _repeatQuestion() async {
    setState(() {
      _statusMessage =
          'Apakah Anda sudah memiliki akun? Katakan "saya punya akun" atau "buat akun baru"';
    });
    await _accessibilityHelper.speak(_statusMessage);
    await _startListening();
  }

  Future<void> _showError(String message) async {
    setState(() => _statusMessage = message);
    await _accessibilityHelper.speak(message);
    await Future.delayed(const Duration(seconds: 3));
    await _repeatQuestion();
  }

  void _handleManualChoice(bool hasAccount) {
    if (hasAccount) {
      _navigateToLogin();
    } else {
      _navigateToRegister();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            children: [
              // ── LOGO TAMTIES ──────────────────────────────────────────
              Expanded(
                flex: 3,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Logo lingkaran hijau
                      Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2E7D32),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF2E7D32)
                                  .withOpacity(0.3),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/icons/Logoapk.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.eco,
                              size: 56,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Nama app
                      ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [Color(0xFF2E7D32), Color(0xFF66BB6A)],
                        ).createShader(bounds),
                        child: const Text(
                          'Tamties',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Taman Tanaman Pintar',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[500],
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── STATUS VOICE ─────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Icon(
                      _isListening ? Icons.mic : Icons.mic_none,
                      size: 36,
                      color: _isListening
                          ? const Color(0xFF2E7D32)
                          : Colors.grey[400],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _statusMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                        height: 1.4,
                      ),
                    ),
                    if (_isProcessing)
                      const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: CircularProgressIndicator(
                          color: Color(0xFF2E7D32),
                          strokeWidth: 3,
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── TOMBOL MANUAL ─────────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed:
                          _isProcessing ? null : () => _handleManualChoice(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 2,
                      ),
                      child: const Text(
                        'Saya Punya Akun',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          _isProcessing ? null : () => _handleManualChoice(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF2E7D32),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        side: const BorderSide(
                          color: Color(0xFF2E7D32),
                          width: 2,
                        ),
                      ),
                      child: const Text(
                        'Buat Akun Baru',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Ulangi pertanyaan
              TextButton(
                onPressed: _isProcessing ? null : _repeatQuestion,
                child: const Text(
                  'Ulangi Pertanyaan',
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF2E7D32),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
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
