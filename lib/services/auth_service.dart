import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/user.dart';
import 'rate_limiter.dart';

class AuthService with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final RateLimiter _rateLimiter = RateLimiter();

  AppUser? _currentUser;
  bool _isLoading = false;
  String? _error;
  bool _isRegistering = false;

  AppUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _currentUser != null;

  Stream<AppUser?> get userChanges {
    return _auth.authStateChanges().asyncMap((user) async {
      if (user != null) {
        await _loadUserData(user.uid);
      } else {
        _currentUser = null;
      }
      notifyListeners();
      return _currentUser;
    });
  }

  Future<void> reloadCurrentUser() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser != null) {
      await _loadUserData(firebaseUser.uid);
    }
  }

  Future<void> _loadUserData(String uid) async {
    try {
      // Jika sedang register, tunggu sebentar sampai data tersimpan di Firestore
      int retries = 0;
      while (_isRegistering && retries < 15) {
        await Future.delayed(const Duration(milliseconds: 200));
        retries++;
      }

      AppUser user;
      try {
        final doc = await _firestore.collection('users').doc(uid).get();
        if (doc.exists) {
          user = AppUser.fromFirestore(doc);
        } else {
          // Jika _currentUser sudah ada dan ID-nya sama, jangan overwrite dengan fallback
          if (_currentUser != null && _currentUser!.id == uid) {
            user = _currentUser!;
          } else {
            final firebaseUser = _auth.currentUser;
            final username = firebaseUser?.email?.split('@').first ?? 'user';
            final displayName = firebaseUser?.displayName ?? username;
            user = AppUser(
              id: uid,
              username: username,
              name: displayName,
              email: firebaseUser?.email ?? '$username@tamties.app',
              createdAt: DateTime.now(),
              lastLoginAt: DateTime.now(),
            );
          }
        }
      } on FirebaseException catch (e) {
        debugPrint('_loadUserData: Firestore read error (${e.code}) - using fallback user data');
        // Gagal baca users collection, gunakan fallback dari Firebase Auth
        final firebaseUser = _auth.currentUser;
        final username = firebaseUser?.email?.split('@').first ?? 'user';
        final displayName = firebaseUser?.displayName ?? username;
        user = AppUser(
          id: uid,
          username: username,
          name: displayName,
          email: firebaseUser?.email ?? '$username@tamties.app',
          createdAt: DateTime.now(),
          lastLoginAt: DateTime.now(),
        );
      }

      // Cek koleksi admins untuk override role secara aman
      try {
        final adminDoc = await _firestore.collection('admins').doc(uid).get();
        if (adminDoc.exists) {
          user = user.copyWith(role: UserRole.admin);
        }
      } catch (adminError) {
        debugPrint('_loadUserData: Bukan admin atau gagal cek role admin: $adminError');
      }

      _currentUser = user;
      notifyListeners();
    } catch (e) {
      debugPrint('_loadUserData error: $e');
      _setError('Gagal memuat data pengguna: $e');
    }
  }

  String _usernameToEmail(String username) =>
      '${username.trim().toLowerCase()}@tamties.app';

  bool _validateUsername(String username) =>
      RegExp(r'^[a-zA-Z0-9_.]{3,20}$').hasMatch(username);

  // ── REGISTER ──────────────────────────────────────────────────────────────
  Future<bool> registerWithUsername({
    required String username,
    String? email,
    required String password,
    String? name,
    AccessibilityLevel accessibilityLevel = AccessibilityLevel.medium,
    bool isElderlyMode = false,
    bool isChildMode = false,
  }) async {
    _isRegistering = true;
    _setLoading(true);
    _clearError();

    final limitResult = await _rateLimiter.checkLimit('register');
    if (!limitResult.allowed) {
      _setError(limitResult.message ?? 'Terlalu banyak pendaftaran.');
      _isRegistering = false;
      _setLoading(false);
      return false;
    }

    try {
      if (!_validateUsername(username)) {
        _setError('Username harus 3-20 karakter, hanya huruf, angka, underscore, dan titik');
        return false;
      }
      if (password.length < 6) {
        _setError('Password minimal 6 karakter');
        return false;
      }

      final targetEmail = (email == null || email.trim().isEmpty)
          ? _usernameToEmail(username)
          : email.trim();

      // Firebase Auth will ensure uniqueness via email (username@tamties.app)

      final UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: targetEmail,
        password: password,
      );

      final displayName = (name != null && name.trim().isNotEmpty)
          ? name.trim()
          : username.trim();
      await result.user!.updateDisplayName(displayName);

      final user = AppUser(
        id: result.user!.uid,
        username: username.trim().toLowerCase(),
        name: displayName,
        email: targetEmail,
        createdAt: DateTime.now(),
        lastLoginAt: DateTime.now(),
        accessibilityLevel: accessibilityLevel,
        isElderlyMode: isElderlyMode,
        isChildMode: isChildMode,
      );

      await _firestore.collection('users').doc(user.id).set(user.toFirestore());
      _currentUser = user;
      _clearError();
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(_getAuthErrorMessage(e));
      return false;
    } catch (e) {
      _setError('Registrasi gagal: $e');
      return false;
    } finally {
      _isRegistering = false;
      _setLoading(false);
    }
  }

  // ── LOGIN ─────────────────────────────────────────────────────────────────
  Future<bool> signInWithUsername({
    required String username,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final limitResult = await _rateLimiter.checkLimit('login', userId: username.toLowerCase());
    if (!limitResult.allowed) {
      _error = limitResult.message ?? 'Terlalu banyak percobaan login. Silakan tunggu sebentar.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    // Validasi input di awal agar user tahu kesalahan sebelum query
    if (username.trim().isEmpty) {
      _error = 'Username tidak boleh kosong';
      _isLoading = false;
      notifyListeners();
      return false;
    }
    if (!_validateUsername(username)) {
      _error = 'Username tidak valid. Gunakan 3-20 karakter (huruf, angka, underscore, titik)';
      _isLoading = false;
      notifyListeners();
      return false;
    }
    if (password.isEmpty) {
      _error = 'Password tidak boleh kosong';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    try {
      debugPrint('AuthService: Querying user by username: $username');
      final userQuery = await _firestore
          .collection('users')
          .where('username', isEqualTo: username.toLowerCase())
          .limit(1)
          .get();

      if (userQuery.docs.isEmpty) {
        debugPrint('AuthService: Username not found in Firestore: $username');
        _error = 'Username tidak ditemukan. Periksa kembali username Anda';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final userData = userQuery.docs.first.data();
      final email = userData['email'] as String? ?? _usernameToEmail(username);
      debugPrint('AuthService: Found user, attempting signInWithEmailAndPassword for: $email');

      final UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      debugPrint('AuthService: Firebase Auth signIn success, uid: ${result.user!.uid}');
      await _loadUserData(result.user!.uid);
      await _rateLimiter.resetLimit('login', userId: username.toLowerCase());

      _isLoading = false;
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('AuthService: FirebaseAuthException ${e.code} - ${e.message}');
      _error = _getAuthErrorMessage(e);
      _isLoading = false;
      notifyListeners();
      return false;
    } on FirebaseException catch (e) {
      // Error dari Firestore (mis. permission-denied, unavailable, network)
      debugPrint('AuthService: FirebaseException ${e.code} - ${e.message}');
      _error = _getFirestoreErrorMessage(e);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e, stackTrace) {
      debugPrint('AuthService: Unexpected error: $e');
      debugPrint('AuthService: StackTrace: $stackTrace');
      final msg = e.toString();
      if (msg.contains('permission-denied') || msg.contains('PERMISSION_DENIED')) {
        _error = 'Akses ditolak oleh server. Kemungkinan rules Firestore belum di-deploy. Hubungi admin.';
      } else if (msg.contains('network') || msg.contains('SocketException') || msg.contains('Failed host lookup')) {
        _error = 'Tidak ada koneksi internet. Periksa jaringan Anda';
      } else if (msg.contains('timeout')) {
        _error = 'Koneksi timeout. Coba lagi dalam beberapa saat';
      } else {
        _error = 'Login gagal. Coba lagi atau hubungi admin jika masalah berlanjut';
      }
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  String _getFirestoreErrorMessage(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Akses ditolak oleh server. Rules Firestore belum di-deploy atau cache lama. Tarik layar untuk refresh atau hubungi admin.';
      case 'unavailable':
        return 'Server tidak tersedia. Periksa koneksi internet Anda';
      case 'deadline-exceeded':
        return 'Koneksi timeout. Coba lagi dalam beberapa saat';
      case 'not-found':
        return 'Username tidak ditemukan. Periksa kembali username Anda';
      case 'unauthenticated':
        return 'Sesi Anda telah berakhir. Silakan login ulang';
      case 'failed-precondition':
        return 'Indeks Firestore belum siap. Tunggu beberapa menit dan coba lagi';
      case 'cancelled':
        return 'Permintaan dibatalkan. Coba lagi';
      case 'resource-exhausted':
        return 'Terlalu banyak permintaan. Tunggu sebentar dan coba lagi';
      default:
        return 'Terjadi kesalahan pada server (${e.code}). Coba lagi nanti';
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
      _currentUser = null;
      notifyListeners();
    } catch (e) {
      _setError('Logout gagal: $e');
    }
  }

  Future<bool> updateUserRole(String userId, UserRole newRole) async {
    _setLoading(true);
    _clearError();
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .update({'role': newRole.toString()});
      if (_currentUser?.id == userId) {
        _currentUser = _currentUser!.copyWith(role: newRole);
        notifyListeners();
      }
      _clearError();
      return true;
    } catch (e) {
      _setError('Gagal update role pengguna: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<List<AppUser>> getAllUsers() async {
    try {
      final snapshot = await _firestore.collection('users').get();
      return snapshot.docs.map((doc) => AppUser.fromFirestore(doc)).toList();
    } catch (e) {
      _setError('Gagal mengambil data pengguna: $e');
      return [];
    }
  }

  Future<bool> resetPassword(String username) async {
    _setLoading(true);
    _clearError();
    try {
      final userQuery = await _firestore
          .collection('users')
          .where('username', isEqualTo: username.toLowerCase())
          .limit(1)
          .get();

      if (userQuery.docs.isEmpty) {
        _setError('Username tidak ditemukan');
        return false;
      }

      final email = userQuery.docs.first.data()['email'] as String?;
      if (email == null || email.endsWith('@tamties.app')) {
        _setError('Akun ini tidak memiliki email yang valid untuk reset password.');
        return false;
      }

      await _auth.sendPasswordResetEmail(email: email);
      _clearError();
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(_getAuthErrorMessage(e));
      return false;
    } catch (e) {
      _setError('Gagal mengirim email reset password: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updateProfile({
    String? name,
    String? username,
    AccessibilityLevel? accessibilityLevel,
    bool? isElderlyMode,
    bool? isChildMode,
    bool? voiceEnabled,
    double? playbackSpeed,
  }) async {
    if (_currentUser == null) return false;
    _setLoading(true);
    _clearError();
    try {
      if (username != null && username != _currentUser!.username) {
        if (!_validateUsername(username)) {
          _setError('Username tidak valid');
          _setLoading(false);
          return false;
        }

        final usernameCheck = await _firestore
            .collection('users')
            .where('username', isEqualTo: username.toLowerCase())
            .get();
        if (usernameCheck.docs.isNotEmpty) {
          _setError('Username sudah terdaftar');
          _setLoading(false);
          return false;
        }

        if (_auth.currentUser != null) {
          await _auth.currentUser!.updateDisplayName(username);
        }
        await _firestore
            .collection('users')
            .doc(_currentUser!.id)
            .update({'username': username.toLowerCase()});
        _currentUser = _currentUser!.copyWith(username: username.toLowerCase());
      } else {
        final updatedUser = _currentUser!.copyWith(
          name: name,
          accessibilityLevel: accessibilityLevel,
          isElderlyMode: isElderlyMode,
          isChildMode: isChildMode,
          voiceEnabled: voiceEnabled,
          playbackSpeed: playbackSpeed,
        );
        await _firestore
            .collection('users')
            .doc(_currentUser!.id)
            .update(updatedUser.toFirestore());
        _currentUser = updatedUser;
      }
      notifyListeners();
      _clearError();
      return true;
    } catch (e) {
      _setError('Gagal update profil: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ── CHANGE PASSWORD ────────────────────────────────────────────────────
  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final firebaseUser = _auth.currentUser;
      if (firebaseUser == null || firebaseUser.email == null) return false;

      // Reauthenticate
      final credential = EmailAuthProvider.credential(
        email: firebaseUser.email!,
        password: oldPassword,
      );
      await firebaseUser.reauthenticateWithCredential(credential);

      // Update password
      await firebaseUser.updatePassword(newPassword);
      return true;
    } catch (e) {
      debugPrint('changePassword error: $e');
      return false;
    }
  }

  Future<bool> toggleFavoriteVideo(String videoId) async {
    if (_currentUser == null) return false;
    try {
      final favoriteVideos = List<String>.from(_currentUser!.favoriteVideos);
      if (favoriteVideos.contains(videoId)) {
        favoriteVideos.remove(videoId);
      } else {
        favoriteVideos.add(videoId);
      }
      await _firestore
          .collection('users')
          .doc(_currentUser!.id)
          .update({'favoriteVideos': favoriteVideos});
      _currentUser = _currentUser!.copyWith(favoriteVideos: favoriteVideos);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Gagal update favorit: $e');
      return false;
    }
  }

  String _getAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'Password terlalu lemah';
      case 'email-already-in-use':
        return 'Username sudah terdaftar';
      case 'invalid-email':
        return 'Username tidak valid';
      case 'user-not-found':
        return 'Username tidak ditemukan';
      case 'wrong-password':
        return 'Password salah';
      case 'user-disabled':
        return 'Akun dinonaktifkan';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan, coba lagi nanti';
      case 'operation-not-allowed':
        return 'Operasi tidak diizinkan';
      default:
        return 'Terjadi kesalahan: ${e.message}';
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
    notifyListeners();
  }
}
