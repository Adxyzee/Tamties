import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../core/theme/accessibility_theme.dart';
import '../core/accessibility/accessibility_helper.dart';
import '../core/utils/app_navigation.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final AccessibilityHelper _accessibilityHelper = AccessibilityHelper();

  bool _isListening = false;
  bool _isPasswordVisible = false;
  bool _isLoading = false;
  String _currentField = 'username';
  String _statusMessage = '';

  @override
  void initState() {
    super.initState();
    _initializeVoice();
  }

  Future<void> _initializeVoice() async {
    await _accessibilityHelper.initialize();
    await _accessibilityHelper
        .speak('Halaman Login. Silakan masukkan username dan password Anda');
  }

  Future<void> _startListening() async {
    if (_isListening) return;
    setState(() {
      _isListening = true;
      _statusMessage = 'Mendengarkan...';
    });

    final success = await _accessibilityHelper.startListening(
      onResult: (command) async => await _handleVoiceCommand(command),
      onError: (error) => _showError('Error: $error'),
    );

    if (!success)
      setState(() {
        _isListening = false;
        _statusMessage = '';
      });
  }

  Future<void> _handleVoiceCommand(String command) async {
    setState(() {
      _isListening = false;
      _statusMessage = '';
    });
    final cmd = command.toLowerCase().trim();

    if (_containsKeywords(cmd, ['username', 'nama pengguna'])) {
      _focusField('username');
    } else if (_containsKeywords(cmd, ['password', 'sandi', 'kata sandi'])) {
      _focusField('password');
    } else if (_containsKeywords(cmd, ['isi', 'ketik', 'tulis', 'input'])) {
      await _startVoiceInput();
    } else if (_containsKeywords(cmd, ['login', 'masuk', 'submit', 'kirim'])) {
      await _login();
    } else if (_containsKeywords(
        cmd, ['bersihkan', 'hapus', 'clear', 'reset'])) {
      _clearForm();
    } else if (_containsKeywords(
        cmd, ['daftar', 'registrasi', 'buat akun', 'register'])) {
      await _navigateToRegister();
    } else if (_containsKeywords(cmd, ['lupa password', 'reset password'])) {
      await _resetPassword();
    } else if (_containsKeywords(cmd, ['bantuan', 'help'])) {
      await _showHelp();
    } else {
      await _showError(
          'Maaf, saya tidak mengerti. Katakan "bantuan" untuk melihat perintah.');
    }
  }

  bool _containsKeywords(String command, List<String> keywords) =>
      keywords.any((k) => command.contains(k));

  void _focusField(String field) {
    setState(() => _currentField = field);
    _accessibilityHelper.speak('Fokus ke field $field');
  }

  Future<void> _startVoiceInput() async {
    await _accessibilityHelper
        .speak('Silakan katakan teks untuk field $_currentField');
    await _accessibilityHelper.startListening(
      onResult: (text) => _insertText(text),
      onError: (error) => _showError('Error input: $error'),
    );
  }

  void _insertText(String text) {
    final controller =
        _currentField == 'username' ? _usernameController : _passwordController;
    controller.text = text;
    setState(() {});
    _accessibilityHelper.speak('Teks dimasukkan: $text');
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) {
      await _accessibilityHelper
          .speak('Mohon periksa kembali username dan password Anda');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mohon periksa kembali username dan password Anda'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
      return;
    }
    setState(() => _isLoading = true);
    final authService = context.read<AuthService>();
    final success = await authService.signInWithUsername(
      username: _usernameController.text.trim(),
      password: _passwordController.text,
    );
    if (success) {
      await _accessibilityHelper
          .speak('Login berhasil! Selamat datang kembali');
      if (mounted) {
        await AppNavigation.navigateWithLoading(context, '/home',
            isReplacement: true);
      }
    } else {
      final errorMsg = authService.error ??
          'Login gagal. Periksa kembali username dan password Anda';
      await _accessibilityHelper.speak(errorMsg);
      if (mounted) {
        setState(() => _statusMessage = errorMsg);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text(errorMsg)),
              ],
            ),
            backgroundColor: Colors.red[700],
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Tutup',
              textColor: Colors.white,
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
            ),
          ),
        );
      }
    }
    setState(() => _isLoading = false);
  }

  void _clearForm() {
    _usernameController.clear();
    _passwordController.clear();
    setState(() {});
    _accessibilityHelper.speak('Form dibersihkan');
  }

  void _togglePasswordVisibility() {
    setState(() => _isPasswordVisible = !_isPasswordVisible);
    _accessibilityHelper.speak(
        _isPasswordVisible ? 'Password ditampilkan' : 'Password disembunyikan');
  }

  Future<void> _navigateToRegister() async {
    await _accessibilityHelper.speak('Mengarahkan ke halaman registrasi');
    if (mounted) Navigator.of(context).pushReplacementNamed('/register');
  }

  Future<void> _resetPassword() async {
    if (_usernameController.text.trim().isEmpty) {
      await _accessibilityHelper
          .speak('Silakan masukkan username terlebih dahulu');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Silakan masukkan username terlebih dahulu'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
      return;
    }
    final authService = context.read<AuthService>();
    final success =
        await authService.resetPassword(_usernameController.text.trim());
    final msg = success
        ? 'Email reset password telah dikirim'
        : authService.error ?? 'Gagal mengirim email reset';
    await _accessibilityHelper.speak(msg);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                success ? Icons.check_circle : Icons.error_outline,
                color: Colors.white,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(msg)),
            ],
          ),
          backgroundColor: success ? Colors.green[700] : Colors.red[700],
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Future<void> _showHelp() async {
    await _accessibilityHelper.speak(
        'Perintah: username, password, isi, login, bersihkan, daftar, lupa password, bantuan');
  }

  Future<void> _showError(String message) async {
    setState(() => _statusMessage = message);
    await _accessibilityHelper.speak(message);
    await Future.delayed(const Duration(seconds: 3));
    if (mounted) setState(() => _statusMessage = '');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.of(context).pushReplacementNamed('/splash');
        }
      },
      child: Scaffold(
        backgroundColor:
            AccessibilityTheme.highContrastTheme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.grey[500],
          title: const Text(
            'Login',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, size: 28, color: Colors.black),
            onPressed: () =>
                Navigator.of(context).pushReplacementNamed('/splash'),
            style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              backgroundColor: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          actions: [
            IconButton(
              icon: Icon(
                _isListening ? Icons.mic : Icons.mic_none,
                size: 26,
                color: Colors.black,
              ),
              onPressed: _startListening,
              style: IconButton.styleFrom(
                minimumSize: const Size(44, 44),
                backgroundColor: Colors.grey[500],
              ),
            ),
          ],
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Username Field
                  TextFormField(
                    controller: _usernameController,
                    keyboardType: TextInputType.text,
                    textCapitalization: TextCapitalization.none,
                    decoration: InputDecoration(
                      labelText: 'Username',
                      hintText: 'Masukkan username Anda',
                      prefixIcon: const Icon(Icons.person),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty)
                        return 'Username tidak boleh kosong';
                      if (!RegExp(r'^[a-zA-Z0-9_.]{3,20}$').hasMatch(value))
                        return 'Username 3-20 karakter, hanya huruf, angka, underscore, dan titik';
                      return null;
                    },
                  ),

                  const SizedBox(height: 20),

                  // Password Field
                  TextFormField(
                    controller: _passwordController,
                    obscureText: !_isPasswordVisible,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      hintText: 'Masukkan password Anda',
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(_isPasswordVisible
                            ? Icons.visibility
                            : Icons.visibility_off),
                        onPressed: _togglePasswordVisibility,
                      ),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty)
                        return 'Password tidak boleh kosong';
                      return null;
                    },
                  ),

                  const SizedBox(height: 30),

                  // Status Message
                  if (_statusMessage.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange[100],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange[300]!),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info, color: Colors.orange),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(_statusMessage,
                                style: const TextStyle(color: Colors.orange)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Login Button
                  Consumer<AuthService>(
                    builder: (context, authService, child) {
                      return ElevatedButton(
                        onPressed: (authService.isLoading || _isLoading)
                            ? null
                            : _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2E7D32),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: (authService.isLoading || _isLoading)
                            ? const CircularProgressIndicator(
                                color: Colors.white)
                            : const Text('Login',
                                style: TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.bold)),
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  // Link ke register & lupa password
                  Row(
                    children: [
                      TextButton(
                        onPressed: _navigateToRegister,
                        child: const Text('Belum punya akun? Daftar',
                            style: TextStyle(
                                fontSize: 14, color: Color(0xFF2E7D32))),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: _resetPassword,
                        child: const Text('Lupa Password?',
                            style: TextStyle(
                                fontSize: 14, color: Color(0xFF2E7D32))),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Help Button
                  OutlinedButton(
                    onPressed: _showHelp,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: const Color(0xFFF5E8FF),
                      side: const BorderSide(
                          color: Color(0xFFC084FC), width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text(
                      'Bantuan Perintah Suara',
                      style: TextStyle(
                        color: Color(0xFF9333EA),
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _accessibilityHelper.stopListening();
    super.dispose();
  }
}
