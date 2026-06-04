import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'accessibility_tts_service.dart';

/// Voice input service untuk semua input field di aplikasi.
/// Singleton pattern agar bisa dipanggil dari mana saja.
class VoiceInputService {
  static final VoiceInputService _instance = VoiceInputService._internal();
  factory VoiceInputService() => _instance;
  VoiceInputService._internal();

  final stt.SpeechToText _speech = stt.SpeechToText();
  final AccessibilityTtsService _tts = AccessibilityTtsService();
  bool _isInitialized = false;
  bool _isListening = false;
  String _lastWords = '';

  /// Initialize speech recognition
  Future<void> init() async {
    if (_isInitialized) return;
    
    try {
      _isInitialized = await _speech.initialize(
        onStatus: (status) {
          if ((status == 'notListening' || status == 'done') && mounted) {
            _isListening = false;
            if (kDebugMode) debugPrint('VoiceInput: Speech status - $status');
          }
        },
        onError: (error) {
          _isListening = false;
          if (kDebugMode) debugPrint('VoiceInput Error: $error');
        },
      );
      if (kDebugMode) debugPrint('VoiceInput: Initialized successfully');
    } catch (e) {
      if (kDebugMode) debugPrint('VoiceInput: Failed to initialize - $e');
    }
  }

  /// Start listening dan kembalikan text
  Future<String?> startListening({
    String? prompt,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    if (!_isInitialized) await init();
    if (!_isInitialized) {
      _tts.speak('Mikrofon tidak tersedia. Periksa izin aplikasi.');
      return null;
    }

    _lastWords = '';
    _isListening = true;

    if (prompt != null && prompt.isNotEmpty) {
      await _tts.speak(prompt);
    }

    try {
      await _speech.listen(
        onResult: (result) {
          _lastWords = result.recognizedWords;
          if (kDebugMode) debugPrint('VoiceInput: "${result.recognizedWords}"');
        },
        listenFor: timeout,
        pauseFor: const Duration(seconds: 4), // Jeda lebih lama sebelum mic mati
        localeId: 'id-ID',
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          cancelOnError: false,
          listenMode: stt.ListenMode.confirmation,
        ),
      );

      // Tunggu sampai selesai
      while (_isListening) {
        await Future.delayed(const Duration(milliseconds: 100));
      }

      _speech.stop();
      return _lastWords.trim().isNotEmpty ? _lastWords.trim() : null;
    } catch (e) {
      if (kDebugMode) debugPrint('VoiceInput: Failed to listen - $e');
      _isListening = false;
      return null;
    }
  }

  /// Stop listening
  void stopListening() {
    _speech.stop();
    _isListening = false;
  }

  /// Cek apakah sedang mendengar
  bool get isListening => _isListening;

  /// Cek apakah tersedia
  bool get isAvailable => _isInitialized;
}

bool mounted = true;
