import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vibration/vibration.dart';

enum AccessibilityMode {
  normal,
  disability,
}

class AccessibilityHelper {
  static final AccessibilityHelper _instance = AccessibilityHelper._internal();
  factory AccessibilityHelper() => _instance;
  AccessibilityHelper._internal();

  late FlutterTts _flutterTts;
  late SpeechToText _speechToText;
  bool _isTtsInitialized = false;
  bool _isSpeechInitialized = false;
  bool _isVoiceControlEnabled = false;
  AccessibilityMode _accessibilityMode = AccessibilityMode.normal;
  double _speechRate = 0.4; // Default slower rate
  double _volume = 1.0;
  double _pitch = 1.0;

  // Getters
  bool get isVoiceControlEnabled => _isVoiceControlEnabled;
  bool get isTtsInitialized => _isTtsInitialized;
  bool get isSpeechInitialized => _isSpeechInitialized;
  AccessibilityMode get accessibilityMode => _accessibilityMode;
  bool get isDisabilityMode => _accessibilityMode == AccessibilityMode.disability;

  Future<void> initialize() async {
    await _initializeTts();
    await _initializeSpeech();
    await _loadSettings();
  }

  Future<void> _initializeTts() async {
    _flutterTts = FlutterTts();
    
    try {
      await _flutterTts.setLanguage("id-ID");
      await _flutterTts.setSpeechRate(_speechRate);
      await _flutterTts.setVolume(_volume);
      await _flutterTts.setPitch(_pitch);
      await _flutterTts.awaitSpeakCompletion(true);
      
      _isTtsInitialized = true;
    } catch (e) {
      debugPrint('TTS initialization failed: $e');
    }
  }

  Future<void> _initializeSpeech() async {
    _speechToText = SpeechToText();
    
    try {
      final available = await _speechToText.initialize(
        onError: (error) => debugPrint('Speech error: $error'),
        onStatus: (status) => debugPrint('Speech status: $status'),
      );
      
      _isSpeechInitialized = available;
    } catch (e) {
      debugPrint('Speech initialization failed: $e');
    }
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isVoiceControlEnabled = prefs.getBool('voice_control_enabled') ?? false;
      _speechRate = prefs.getDouble('speech_rate') ?? 0.4;
      _volume = prefs.getDouble('speech_volume') ?? 1.0;
      _pitch = prefs.getDouble('speech_pitch') ?? 1.0;
      
      final modeIndex = prefs.getInt('accessibility_mode') ?? 0;
      _accessibilityMode = AccessibilityMode.values[modeIndex];
      
      if (_isTtsInitialized) {
        await _flutterTts.setSpeechRate(_speechRate);
        await _flutterTts.setVolume(_volume);
        await _flutterTts.setPitch(_pitch);
      }
    } catch (e) {
      debugPrint('Failed to load accessibility settings: $e');
    }
  }

  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('voice_control_enabled', _isVoiceControlEnabled);
      await prefs.setDouble('speech_rate', _speechRate);
      await prefs.setDouble('speech_volume', _volume);
      await prefs.setDouble('speech_pitch', _pitch);
      await prefs.setInt('accessibility_mode', _accessibilityMode.index);
    } catch (e) {
      debugPrint('Failed to save accessibility settings: $e');
    }
  }

  // Text-to-Speech Methods
  Future<void> speak(String text, {bool interrupt = false}) async {
    if (!_isTtsInitialized || !isDisabilityMode) return;
    
    try {
      if (interrupt) {
        await _flutterTts.stop();
      }
      
      await _flutterTts.speak(text);
    } catch (e) {
      debugPrint('TTS speak failed: $e');
    }
  }

  Future<void> stop() async {
    if (_isTtsInitialized) {
      try {
        await _flutterTts.stop();
      } catch (e) {
        debugPrint('TTS stop failed: $e');
      }
    }
  }

  Future<void> pause() async {
    if (_isTtsInitialized) {
      try {
        await _flutterTts.pause();
      } catch (e) {
        debugPrint('TTS pause failed: $e');
      }
    }
  }

  // Speech-to-Text Methods
  Future<bool> startListening({
    required Function(String) onResult,
    Function(String)? onError,
  }) async {
    if (!_isSpeechInitialized || !_isVoiceControlEnabled) return false;
    
    try {
      await _speechToText.listen(
        onResult: (result) {
          final words = result.recognizedWords.toLowerCase();
          onResult(words);
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        partialResults: false,
        cancelOnError: true,
        listenMode: ListenMode.confirmation,
      );
      
      // Provide haptic feedback
      await Vibration.vibrate(duration: 100);
      await speak('Mendengarkan perintah suara...');
      
      return true;
    } catch (e) {
      debugPrint('Speech listening failed: $e');
      if (onError != null) {
        onError(e.toString());
      }
      return false;
    }
  }

  Future<void> stopListening() async {
    if (_isSpeechInitialized) {
      try {
        await _speechToText.stop();
        await Vibration.vibrate(duration: 50);
      } catch (e) {
        debugPrint('Speech stop failed: $e');
      }
    }
  }

  bool get isListening => _speechToText.isListening;

  // Settings Methods
  Future<void> setAccessibilityMode(AccessibilityMode mode) async {
    _accessibilityMode = mode;
    if (mode == AccessibilityMode.normal) {
      _isVoiceControlEnabled = false;
    } else {
      _isVoiceControlEnabled = true;
    }
    await _saveSettings();
  }

  Future<void> setVoiceControlEnabled(bool enabled) async {
    _isVoiceControlEnabled = enabled;
    await _saveSettings();
    
    if (enabled) {
      await speak('Kontrol suara diaktifkan');
    } else {
      await speak('Kontrol suara dinonaktifkan');
    }
  }

  Future<void> setSpeechRate(double rate) async {
    _speechRate = rate.clamp(0.1, 2.0);
    if (_isTtsInitialized) {
      await _flutterTts.setSpeechRate(_speechRate);
    }
    await _saveSettings();
  }

  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0);
    if (_isTtsInitialized) {
      await _flutterTts.setVolume(_volume);
    }
    await _saveSettings();
  }

  Future<void> setPitch(double pitch) async {
    _pitch = pitch.clamp(0.5, 2.0);
    if (_isTtsInitialized) {
      await _flutterTts.setPitch(_pitch);
    }
    await _saveSettings();
  }

  // Voice Command Processing
  VoiceCommand? processVoiceCommand(String command) {
    final lowerCommand = command.toLowerCase();
    
    // Navigation commands
    if (lowerCommand.contains('kembali') || lowerCommand.contains('back')) {
      return VoiceCommand.back;
    }
    if (lowerCommand.contains('beranda') || lowerCommand.contains('home')) {
      return VoiceCommand.home;
    }
    if (lowerCommand.contains('video') || lowerCommand.contains('tonton')) {
      return VoiceCommand.videos;
    }
    if (lowerCommand.contains('tambah video') || lowerCommand.contains('add video')) {
      return VoiceCommand.addVideo;
    }
    if (lowerCommand.contains('daftar video') || lowerCommand.contains('video list')) {
      return VoiceCommand.videoList;
    }
    
    // Player controls
    if (lowerCommand.contains('play') || lowerCommand.contains('mainkan')) {
      return VoiceCommand.play;
    }
    if (lowerCommand.contains('pause') || lowerCommand.contains('jeda')) {
      return VoiceCommand.pause;
    }
    if (lowerCommand.contains('stop') || lowerCommand.contains('berhenti')) {
      return VoiceCommand.stop;
    }
    if (lowerCommand.contains('next') || lowerCommand.contains('selanjutnya')) {
      return VoiceCommand.next;
    }
    if (lowerCommand.contains('previous') || lowerCommand.contains('sebelumnya')) {
      return VoiceCommand.previous;
    }
    if (lowerCommand.contains('cepatkan') || lowerCommand.contains('speed up')) {
      return VoiceCommand.speedUp;
    }
    if (lowerCommand.contains('perlambat') || lowerCommand.contains('slow down')) {
      return VoiceCommand.slowDown;
    }
    if (lowerCommand.contains('subtitle') || lowerCommand.contains('takarir')) {
      return VoiceCommand.toggleSubtitle;
    }
    if (lowerCommand.contains('favorit') || lowerCommand.contains('favorite')) {
      return VoiceCommand.toggleFavorite;
    }
    
    // Accessibility commands
    if (lowerCommand.contains('baca') || lowerCommand.contains('bacakan')) {
      return VoiceCommand.read;
    }
    if (lowerCommand.contains('henti baca') || lowerCommand.contains('stop reading')) {
      return VoiceCommand.stopReading;
    }
    if (lowerCommand.contains('perbesar') || lowerCommand.contains('zoom in')) {
      return VoiceCommand.zoomIn;
    }
    if (lowerCommand.contains('perkecil') || lowerCommand.contains('zoom out')) {
      return VoiceCommand.zoomOut;
    }
    
    // Settings commands
    if (lowerCommand.contains('pengaturan') || lowerCommand.contains('settings')) {
      return VoiceCommand.settings;
    }
    if (lowerCommand.contains('aksesibilitas') || lowerCommand.contains('accessibility')) {
      return VoiceCommand.accessibility;
    }
    if (lowerCommand.contains('bantuan') || lowerCommand.contains('help')) {
      return VoiceCommand.help;
    }
    if (lowerCommand.contains('mode sederhana') || lowerCommand.contains('simple mode')) {
      return VoiceCommand.simpleMode;
    }
    if (lowerCommand.contains('mode anak') || lowerCommand.contains('child mode')) {
      return VoiceCommand.childMode;
    }
    if (lowerCommand.contains('mode lansia') || lowerCommand.contains('elderly mode')) {
      return VoiceCommand.elderlyMode;
    }
    
    // Search commands
    if (lowerCommand.contains('cari') || lowerCommand.contains('search')) {
      return VoiceCommand.search;
    }
    if (lowerCommand.contains('filter') || lowerCommand.contains('saring')) {
      return VoiceCommand.filter;
    }
    
    return null;
  }

  // Accessibility announcements
  Future<void> announceScreenChange(String screenName) async {
    await speak('Layar $screenName');
  }

  Future<void> announceButtonPress(String buttonName) async {
    await speak('Tombol $buttonName ditekan');
    await Vibration.vibrate(duration: 50);
  }

  Future<void> announceError(String error) async {
    await speak('Terjadi kesalahan: $error');
    await Vibration.vibrate(pattern: [0, 100, 50, 100]);
  }

  Future<void> announceSuccess(String message) async {
    await speak(message);
    await Vibration.vibrate(duration: 100);
  }

  // Haptic feedback
  Future<void> provideHapticFeedback(HapticType type) async {
    try {
      switch (type) {
        case HapticType.light:
          await Vibration.vibrate(duration: 50);
          break;
        case HapticType.medium:
          await Vibration.vibrate(duration: 100);
          break;
        case HapticType.heavy:
          await Vibration.vibrate(duration: 200);
          break;
        case HapticType.success:
          await Vibration.vibrate(duration: 100);
          break;
        case HapticType.error:
          await Vibration.vibrate(pattern: [0, 100, 50, 100]);
          break;
        case HapticType.warning:
          await Vibration.vibrate(pattern: [0, 50, 30, 50]);
          break;
      }
    } catch (e) {
      debugPrint('Haptic feedback failed: $e');
    }
  }

  void dispose() {
    _flutterTts.stop();
    _speechToText.stop();
  }
}

enum VoiceCommand {
  // Navigation
  back,
  home,
  videos,
  scan,
  alarm,
  achievements,
  addVideo,
  videoList,
  
  // Player controls
  play,
  pause,
  stop,
  next,
  previous,
  speedUp,
  slowDown,
  toggleSubtitle,
  toggleFavorite,
  
  // Accessibility
  read,
  stopReading,
  zoomIn,
  zoomOut,
  
  // Settings
  settings,
  accessibility,
  help,
  simpleMode,
  childMode,
  elderlyMode,
  
  // Search and Filter
  search,
  filter,
}

enum HapticType {
  light,
  medium,
  heavy,
  success,
  error,
  warning,
}
