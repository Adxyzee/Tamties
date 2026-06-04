import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// Rate Limiter untuk keamanan aplikasi Tamties.
/// Mencegah brute-force login, spam request, dan penyalahgunaan fitur.
class RateLimiter {
  static final RateLimiter _instance = RateLimiter._internal();
  factory RateLimiter() => _instance;
  RateLimiter._internal();

  SharedPreferences? _prefs;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ── Konfigurasi batas per fitur ────────────────────────────────────────────
  static const _configs = {
    // Login: max 5 percobaan per 10 menit → lockout 15 menit
    'login': _RateConfig(maxAttempts: 5, windowSeconds: 600, lockoutSeconds: 900),

    // Register: max 3 akun per jam dari satu device
    'register': _RateConfig(maxAttempts: 3, windowSeconds: 3600, lockoutSeconds: 3600),

    // Scan tanaman: max 20 scan per menit (PlantNet API)
    'scan_plantnet': _RateConfig(maxAttempts: 20, windowSeconds: 60, lockoutSeconds: 30),

    // Gemini AI: max 10 request per menit
    'scan_gemini': _RateConfig(maxAttempts: 10, windowSeconds: 60, lockoutSeconds: 30),

    // Tambah video (admin): max 20 per jam
    'add_video': _RateConfig(maxAttempts: 20, windowSeconds: 3600, lockoutSeconds: 300),

    // Tambah alarm: max 50 per hari
    'add_alarm': _RateConfig(maxAttempts: 50, windowSeconds: 86400, lockoutSeconds: 60),

    // Community post: max 10 post per 10 menit
    'community_post': _RateConfig(maxAttempts: 10, windowSeconds: 600, lockoutSeconds: 120),
  };

  // ── Cek apakah aksi diizinkan ──────────────────────────────────────────────
  /// Kembalikan [RateLimitResult] yang berisi:
  /// - allowed: true jika boleh, false jika diblokir
  /// - remainingAttempts: sisa percobaan yang diizinkan
  /// - retryAfterSeconds: berapa detik lagi user bisa mencoba
  Future<RateLimitResult> checkLimit(String action, {String? userId}) async {
    await _ensureInitialized();

    final config = _configs[action];
    if (config == null) {
      // Aksi tidak diatur → izinkan
      return const RateLimitResult(allowed: true, remainingAttempts: 999);
    }

    final key = _buildKey(action, userId);
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    // Cek apakah sedang dalam periode lockout
    final lockoutKey = '${key}_lockout_until';
    final lockoutUntil = _prefs!.getInt(lockoutKey) ?? 0;
    if (now < lockoutUntil) {
      final retryAfter = lockoutUntil - now;
      return RateLimitResult(
        allowed: false,
        remainingAttempts: 0,
        retryAfterSeconds: retryAfter,
        message: _lockoutMessage(action, retryAfter),
      );
    }

    // Ambil daftar timestamp percobaan dalam window terakhir
    final attemptsKey = '${key}_attempts';
    final attemptsJson = _prefs!.getString(attemptsKey) ?? '[]';
    List<int> attempts = List<int>.from(jsonDecode(attemptsJson));

    // Buang percobaan di luar window
    final windowStart = now - config.windowSeconds;
    attempts = attempts.where((t) => t >= windowStart).toList();

    if (attempts.length >= config.maxAttempts) {
      // Terapkan lockout
      final lockoutUntilNew = now + config.lockoutSeconds;
      await _prefs!.setInt(lockoutKey, lockoutUntilNew);
      await _prefs!.setString(attemptsKey, jsonEncode([]));

      return RateLimitResult(
        allowed: false,
        remainingAttempts: 0,
        retryAfterSeconds: config.lockoutSeconds,
        message: _lockoutMessage(action, config.lockoutSeconds),
      );
    }

    // Rekam percobaan ini
    attempts.add(now);
    await _prefs!.setString(attemptsKey, jsonEncode(attempts));

    return RateLimitResult(
      allowed: true,
      remainingAttempts: config.maxAttempts - attempts.length,
    );
  }

  // ── Reset limit (misal setelah login berhasil) ─────────────────────────────
  Future<void> resetLimit(String action, {String? userId}) async {
    await _ensureInitialized();
    final key = _buildKey(action, userId);
    await _prefs!.remove('${key}_attempts');
    await _prefs!.remove('${key}_lockout_until');
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  String _buildKey(String action, String? userId) {
    return userId != null ? 'rl_${action}_$userId' : 'rl_$action';
  }

  String _lockoutMessage(String action, int seconds) {
    final minutes = (seconds / 60).ceil();
    switch (action) {
      case 'login':
        return 'Terlalu banyak percobaan login. Coba lagi dalam $minutes menit.';
      case 'register':
        return 'Terlalu banyak pendaftaran. Coba lagi dalam $minutes menit.';
      case 'scan_plantnet':
      case 'scan_gemini':
        return 'Terlalu banyak scan. Tunggu sebentar dan coba lagi.';
      case 'community_post':
        return 'Terlalu banyak postingan. Coba lagi dalam $minutes menit.';
      default:
        return 'Terlalu banyak permintaan. Coba lagi dalam $minutes menit.';
    }
  }

  Future<void> _ensureInitialized() async {
    if (_prefs == null) await initialize();
  }
}

// ── Config per aksi ──────────────────────────────────────────────────────────
class _RateConfig {
  final int maxAttempts;
  final int windowSeconds;
  final int lockoutSeconds;

  const _RateConfig({
    required this.maxAttempts,
    required this.windowSeconds,
    required this.lockoutSeconds,
  });
}

// ── Hasil cek rate limit ─────────────────────────────────────────────────────
class RateLimitResult {
  final bool allowed;
  final int remainingAttempts;
  final int retryAfterSeconds;
  final String? message;

  const RateLimitResult({
    required this.allowed,
    required this.remainingAttempts,
    this.retryAfterSeconds = 0,
    this.message,
  });
}
