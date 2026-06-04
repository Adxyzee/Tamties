import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service TTS global untuk fitur aksesibilitas.
/// Singleton — cukup buat satu instance, dipakai di seluruh app.
/// 
/// Cara pakai:
///   TtsAccessibilityService.instance.speakOnTap("Nama Tombol");
///   TtsAccessibilityService.instance.isEnabled  → cek apakah fitur aktif
class TtsAccessibilityService {
  static final TtsAccessibilityService instance =
      TtsAccessibilityService._internal();
  TtsAccessibilityService._internal();

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  bool _enabled = false; // hanya aktif jika mode aksesibilitas ON

  bool get isEnabled => _enabled;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    await _tts.setLanguage('id-ID');
    await _tts.setSpeechRate(0.48);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);

    // Load preferensi dari storage
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool('tts_tap_enabled') ?? false;
  }

  Future<void> setEnabled(bool value) async {
    _enabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tts_tap_enabled', value);
    if (value) {
      await speak('Fitur baca layar diaktifkan');
    }
  }

  /// Baca teks tertentu — hanya jika fitur aktif.
  Future<void> speakOnTap(String text) async {
    if (!_enabled || text.trim().isEmpty) return;
    HapticFeedback.selectionClick();
    await _tts.stop();
    await _tts.speak(text.trim());
  }

  /// Baca teks tertentu — tidak peduli fitur aktif/tidak (dipanggil eksplisit).
  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;
    await _tts.stop();
    await _tts.speak(text.trim());
  }

  Future<void> stop() async {
    await _tts.stop();
  }

  void dispose() {
    _tts.stop();
  }
}
