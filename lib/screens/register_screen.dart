import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../core/theme/accessibility_theme.dart';
import '../core/accessibility/accessibility_helper.dart';
import '../core/utils/app_navigation.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final AccessibilityHelper _accessibilityHelper = AccessibilityHelper();

  bool _isListening = false;
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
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
        .speak('Halaman Registrasi. Silakan lengkapi data diri Anda');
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

    if (_containsKeywords(cmd, ['nama', 'nama lengkap'])) {
      _focusField('name');
    } else if (_containsKeywords(cmd, ['username', 'nama pengguna'])) {
      _focusField('username');
    } else if (_containsKeywords(
        cmd, ['konfirmasi password', 'ulangi password'])) {
      _focusField('confirmPassword');
    } else if (_containsKeywords(cmd, ['password', 'sandi'])) {
      _focusField('password');
    } else if (_containsKeywords(cmd, ['isi', 'ketik', 'tulis', 'input'])) {
      await _startVoiceInput();
    } else if (_containsKeywords(
        cmd, ['daftar', 'registrasi', 'register', 'submit'])) {
      await _register();
    } else if (_containsKeywords(cmd, ['bersihkan', 'hapus', 'clear'])) {
      _clearForm();
    } else if (_containsKeywords(cmd, ['login', 'masuk', 'sudah punya akun'])) {
      await _navigateToLogin();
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
    final controllers = {
      'name': _nameController,
      'username': _usernameController,
      'password': _passwordController,
      'confirmPassword': _confirmPasswordController,
    };
    controllers[_currentField]?.text = text;
    setState(() {});
    _accessibilityHelper.speak('Teks dimasukkan: $text');
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) {
      await _accessibilityHelper.speak('Mohon periksa kembali data Anda');
      return;
    }
    if (_passwordController.text != _confirmPasswordController.text) {
      await _accessibilityHelper
          .speak('Password dan konfirmasi password tidak sama');
      return;
    }

    setState(() => _isLoading = true);
    final authService = context.read<AuthService>();
    final success = await authService.registerWithUsername(
      username: _usernameController.text.trim(),
      name: _nameController.text.trim(),
      password: _passwordController.text,
    );

    if (success) {
      await _accessibilityHelper.speak('Registrasi berhasil! Selamat datang');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Registrasi berhasil! Selamat datang')),
        );
        await AppNavigation.navigateWithLoading(context, '/login',
            isReplacement: true);
      }
    } else {
      await _showError(authService.error ?? 'Registrasi gagal');
    }
    setState(() => _isLoading = false);
  }

  void _clearForm() {
    _nameController.clear();
    _usernameController.clear();
    _passwordController.clear();
    _confirmPasswordController.clear();
    setState(() {});
    _accessibilityHelper.speak('Form dibersihkan');
  }

  void _togglePasswordVisibility() {
    setState(() {
      _isPasswordVisible = !_isPasswordVisible;
      _isConfirmPasswordVisible = !_isConfirmPasswordVisible;
    });
    _accessibilityHelper.speak(
        _isPasswordVisible ? 'Password ditampilkan' : 'Password disembunyikan');
  }

  Future<void> _navigateToLogin() async {
    await _accessibilityHelper.speak('Mengarahkan ke halaman login');
    if (mounted) Navigator.of(context).pushReplacementNamed('/login');
  }

  Future<void> _showHelp() async {
    await _accessibilityHelper.speak(
        'Perintah: nama lengkap, username, password, konfirmasi password, isi, daftar, bersihkan, login, bantuan');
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
            'Registrasi',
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
                  const SizedBox(height: 20),

                  // Nama Lengkap
                  TextFormField(
                    controller: _nameController,
                    keyboardType: TextInputType.name,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: 'Nama Lengkap',
                      hintText: 'Masukkan nama lengkap Anda',
                      prefixIcon: const Icon(Icons.person),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty)
                        return 'Nama lengkap tidak boleh kosong';
                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  // Username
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

                  // Password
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
                      if (value.length < 6)
                        return 'Password minimal 6 karakter';
                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  // Konfirmasi Password
                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: !_isConfirmPasswordVisible,
                    decoration: InputDecoration(
                      labelText: 'Konfirmasi Password',
                      hintText: 'Masukkan kembali password Anda',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(_isConfirmPasswordVisible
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
                        return 'Konfirmasi password tidak boleh kosong';
                      if (value != _passwordController.text)
                        return 'Password tidak sama';
                      return null;
                    },
                  ),

                  const SizedBox(height: 24),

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
                    const SizedBox(height: 16),
                  ],

                  // Tombol Daftar
                  Consumer<AuthService>(
                    builder: (context, authService, child) {
                      return ElevatedButton(
                        onPressed: (authService.isLoading || _isLoading)
                            ? null
                            : _register,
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
                            : const Text('Daftar',
                                style: TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.bold)),
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  // Link ke login
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Sudah punya akun? '),
                      TextButton(
                        onPressed: _navigateToLogin,
                        child: const Text('Login',
                            style: TextStyle(
                                fontSize: 15,
                                color: Color(0xFF2E7D32),
                                fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Help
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
    _nameController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _accessibilityHelper.stopListening();
    super.dispose();
  }
}
