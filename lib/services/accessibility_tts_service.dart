import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Global TTS service untuk accessibility di semua screen.
/// Singleton pattern agar bisa dipanggil dari mana saja.
class AccessibilityTtsService {
  static final AccessibilityTtsService _instance = AccessibilityTtsService._internal();
  factory AccessibilityTtsService() => _instance;
  AccessibilityTtsService._internal();

  final FlutterTts _tts = FlutterTts();
  bool _isInitialized = false;
  bool _isSpeaking = false;
  bool isTtsEnabled = true;

  /// Initialize TTS engine
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      isTtsEnabled = prefs.getBool('accessibility_tts_enabled') ?? true;
    } catch (_) {}

    if (_isInitialized) return;
    
    try {
      await _tts.setLanguage("id-ID");
      await _tts.setSpeechRate(0.8); // Sedikit lebih lambat untuk aksesibilitas
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);
      
      _tts.setStartHandler(() {
        _isSpeaking = true;
        if (kDebugMode) debugPrint('TTS: Started speaking');
      });
      
      _tts.setCompletionHandler(() {
        _isSpeaking = false;
        if (kDebugMode) debugPrint('TTS: Finished speaking');
      });
      
      _tts.setErrorHandler((msg) {
        _isSpeaking = false;
        if (kDebugMode) debugPrint('TTS Error: $msg');
      });
      
      _isInitialized = true;
      if (kDebugMode) debugPrint('TTS: Initialized successfully');
    } catch (e) {
      if (kDebugMode) debugPrint('TTS: Failed to initialize - $e');
    }
  }

  /// Speak text dengan queue
  Future<void> speak(String text) async {
    if (!isTtsEnabled) return;
    if (!_isInitialized) await init();
    
    if (text.trim().isEmpty) return;
    
    try {
      // Hentikan pembicaraan sebelumnya jika ada
      if (_isSpeaking) {
        await _tts.stop();
      }
      
      await _tts.speak(text);
      if (kDebugMode) debugPrint('TTS: Speaking - "$text"');
    } catch (e) {
      if (kDebugMode) debugPrint('TTS: Failed to speak - $e');
    }
  }

  /// Hentikan pembicaraan
  Future<void> stop() async {
    if (!_isInitialized) return;
    
    try {
      await _tts.stop();
      _isSpeaking = false;
      if (kDebugMode) debugPrint('TTS: Stopped');
    } catch (e) {
      if (kDebugMode) debugPrint('TTS: Failed to stop - $e');
    }
  }

  /// Cek apakah sedang berbicara
  bool get isSpeaking => _isSpeaking;

  /// Bersihkan resources
  Future<void> dispose() async {
    try {
      await _tts.stop();
      // FlutterTts tidak punya method shutdown, cukup stop
      _isInitialized = false;
      _isSpeaking = false;
    } catch (e) {
      if (kDebugMode) debugPrint('TTS: Failed to dispose - $e');
    }
  }
}
