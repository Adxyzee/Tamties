import 'package:speech_to_text/speech_to_text.dart' as stt;

/// Handler untuk voice commands (speech-to-text)
/// Memungkinkan user mengontrol aplikasi dengan suara
class VoiceCommands {
  static final VoiceCommands _instance = VoiceCommands._internal();
  factory VoiceCommands() => _instance;
  VoiceCommands._internal();

  final stt.SpeechToText _speech = stt.SpeechToText();

  bool _isListening = false;
  bool _isInitialized = false;

  // Daftar command yang tersedia
  final List<String> _availableCommands = [
    'scan',
    'home',
    'alarm',
    'pengaturan',
    'kembali',
    'berhenti',
    'baca',
    'ulang',
  ];

  /// Inisialisasi speech-to-text
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _isInitialized = await _speech.initialize(
        onError: (error) => print('Speech error: $error'),
        onStatus: (status) => print('Speech status: $status'),
      );
      print('Voice Commands initialized: $_isInitialized');
    } catch (e) {
      print('Failed to initialize Voice Commands: $e');
    }
  }

  /// Mulai mendengarkan voice command
  Future<void> startListening({
    required Function(String command) onCommandRecognized,
    Function(String)? onPartialResult,
  }) async {
    if (!_isInitialized) await initialize();
    if (_isListening) return;

    try {
      await _speech.listen(
        onResult: (result) {
          final recognizedText = result.recognizedWords.toLowerCase();

          // Handle partial results
          if (onPartialResult != null && !result.finalResult) {
            onPartialResult(recognizedText);
          }

          // Handle final result
          if (result.finalResult && recognizedText.isNotEmpty) {
            final command = _parseCommand(recognizedText);
            if (command.isNotEmpty) {
              onCommandRecognized(command);
            }
          }
        },
        localeId: 'id_ID', // Bahasa Indonesia
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
      );
      _isListening = true;
    } catch (e) {
      print('Start listening error: $e');
    }
  }

  /// Berhenti mendengarkan
  Future<void> stopListening() async {
    if (!_isListening) return;

    try {
      await _speech.stop();
      _isListening = false;
    } catch (e) {
      print('Stop listening error: $e');
    }
  }

  /// Parse teks yang dikenali menjadi command
  String _parseCommand(String text) {
    text = text.toLowerCase().trim();

    // Mapping kata-kata ke command
    final commandMap = {
      'scan': ['scan', 'pindai', 'kamera', 'foto'],
      'home': ['home', 'beranda', 'utama', 'kembali ke menu'],
      'alarm': ['alarm', 'pengingat', 'ingat', 'waktu'],
      'pengaturan': ['pengaturan', 'setting', 'setelan', 'konfigurasi'],
      'kembali': ['kembali', 'back', 'mundur'],
      'berhenti': ['berhenti', 'stop', 'selesai', 'cukup'],
      'baca': ['baca', 'bacakan', 'dengar', 'suara'],
      'ulang': ['ulang', 'repeat', 'lagi'],
    };

    for (final entry in commandMap.entries) {
      for (final keyword in entry.value) {
        if (text.contains(keyword)) {
          print('Command recognized: ${entry.key} from "$text"');
          return entry.key;
        }
      }
    }

    // Jika tidak ada command yang cocok
    if (text.isNotEmpty) {
      print('Unknown command: "$text"');
    }
    return '';
  }

  /// Cek apakah sedang mendengarkan
  bool get isListening => _isListening;

  /// Cek apakah sudah diinisialisasi
  bool get isInitialized => _isInitialized;

  /// Dapatkan daftar command yang tersedia
  List<String> get availableCommands => List.unmodifiable(_availableCommands);

  /// Cek apakah speech-to-text tersedia di device
  Future<bool> checkAvailability() async {
    return await _speech.isAvailable();
  }
}

/// Enum untuk tipe command
enum CommandType {
  scan,
  home,
  alarm,
  settings,
  back,
  stop,
  read,
  repeat,
  unknown,
}

/// Helper untuk convert string ke CommandType
CommandType stringToCommandType(String command) {
  switch (command.toLowerCase()) {
    case 'scan':
      return CommandType.scan;
    case 'home':
      return CommandType.home;
    case 'alarm':
      return CommandType.alarm;
    case 'pengaturan':
      return CommandType.settings;
    case 'kembali':
      return CommandType.back;
    case 'berhenti':
      return CommandType.stop;
    case 'baca':
      return CommandType.read;
    case 'ulang':
      return CommandType.repeat;
    default:
      return CommandType.unknown;
  }
}
