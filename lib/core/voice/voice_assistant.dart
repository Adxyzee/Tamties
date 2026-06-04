import 'package:flutter_tts/flutter_tts.dart';

class VoiceAssistant {
  static final VoiceAssistant _instance = VoiceAssistant._internal();
  factory VoiceAssistant() => _instance;
  VoiceAssistant._internal();

  final FlutterTts _flutterTts = FlutterTts();
  bool _isSpeaking = false;

  Future<void> init() async {
    await _flutterTts.setLanguage("id-ID");
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);

    _flutterTts.setStartHandler(() {
      _isSpeaking = true;
    });

    _flutterTts.setCompletionHandler(() {
      _isSpeaking = false;
    });

    _flutterTts.setErrorHandler((msg) {
      _isSpeaking = false;
    });
  }

  Future<void> speak(String text) async {
    await stop(); // Stop any ongoing speech before starting a new one
    await _flutterTts.speak(text);
  }

  Future<void> stop() async {
    if (_isSpeaking) {
      await _flutterTts.stop();
      _isSpeaking = false;
    }
  }

  // Pre-defined sentences
  Future<void> speakWelcome() async {
    await speak("Selamat datang di Taman Teman. Aplikasi pendamping tanaman Anda.");
  }

  Future<void> speakHomeMenu() async {
    await speak("Menu Utama. Tombol Scan Tanaman di atas. Tombol Alarm di tengah. Pengaturan di bawah.");
  }

  Future<void> speakScanInstructions() async {
    await speak("Arahkan kamera ke tanaman. Mendeteksi...");
  }

  Future<void> speakScanResult(String plantName) async {
    await speak("Ini adalah $plantName");
  }

  Future<void> speakPlantDetail(String plantName, String scientificName, String benefits) async {
    await speak("$plantName, nama ilmiah $scientificName. Manfaatnya untuk $benefits");
  }

  Future<void> speakBackToHome() async {
    await speak("Kembali ke Menu Utama");
  }
}
