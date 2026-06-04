import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../core/accessibility/tts_accessibility_service.dart';

/// Daftar perintah suara yang dikenali.
const List<Map<String, dynamic>> _voiceCommands = [
  {
    'keywords': ['beranda', 'home', 'utama', 'pulang', 'halaman utama'],
    'action': 'home',
    'label': 'Pergi ke Beranda',
  },
  {
    'keywords': ['komunitas', 'komuniti', 'forum', 'grup'],
    'action': 'community',
    'label': 'Buka Komunitas',
  },
  {
    'keywords': ['produk', 'belanja', 'toko', 'affiliate', 'afiliasi', 'produk afiliasi'],
    'action': 'products',
    'label': 'Lihat Produk',
  },
  {
    'keywords': ['video', 'youtube', 'tonton', 'putar', 'edukasi'],
    'action': 'video',
    'label': 'Buka Video',
  },
  {
    'keywords': ['scan', 'kamera', 'pindai', 'foto', 'identifikasi', 'tanaman'],
    'action': 'scan',
    'label': 'Buka Kamera Scan',
  },
  {
    'keywords': ['alarm', 'pengingat', 'reminder', 'jadwal', 'atur waktu'],
    'action': 'alarm',
    'label': 'Buka Alarm',
  },
  {
    'keywords': ['pencapaian', 'achievement', 'prestasi', 'penghargaan', 'poin'],
    'action': 'achievement',
    'label': 'Lihat Pencapaian',
  },
  {
    'keywords': ['pengaturan', 'aksesibilitas', 'setting', 'akses', 'setelan'],
    'action': 'accessibility',
    'label': 'Pengaturan Aksesibilitas',
  },
  {
    'keywords': ['keluar', 'logout', 'sign out', 'exit', 'log out'],
    'action': 'logout',
    'label': 'Keluar Akun',
  },
  {
    'keywords': ['tutup', 'batal', 'close', 'cancel', 'tidak'],
    'action': 'close',
    'label': 'Tutup',
  },
];

/// Widget maskot suara "Tami" — floating overlay di semua halaman user.
/// 
/// Letakkan di dalam [Stack] pada body Scaffold:
/// ```dart
/// body: Stack(children: [
///   MainContent(),
///   VoiceMascotWidget(onCommand: _handleCommand),
/// ]),
/// ```
class VoiceMascotWidget extends StatefulWidget {
  final void Function(String action, String label)? onCommand;

  const VoiceMascotWidget({super.key, this.onCommand});

  @override
  State<VoiceMascotWidget> createState() => _VoiceMascotWidgetState();
}

class _VoiceMascotWidgetState extends State<VoiceMascotWidget>
    with TickerProviderStateMixin {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final TtsAccessibilityService _tts = TtsAccessibilityService.instance;

  bool _isExpanded = false;
  bool _isListening = false;
  bool _speechAvailable = false;
  String _statusText = 'Ketuk untuk bicara';
  String _lastWords = '';
  String? _matchedLabel;
  bool _isNavigating = false;
  bool _isWatering = false;

  late AnimationController _pulseCtrl;
  late AnimationController _expandCtrl;
  late AnimationController _wateringCtrl;
  late Animation<double> _pulseAnim;
  late Animation<double> _expandAnim;
  late Animation<double> _wateringAnim;

  @override
  void initState() {
    super.initState();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _expandCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );

    _wateringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _pulseAnim = Tween<double>(begin: 1.0, end: 1.13).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _expandAnim =
        CurvedAnimation(parent: _expandCtrl, curve: Curves.easeOutBack);

    _wateringAnim = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _wateringCtrl, curve: Curves.elasticOut),
    );

    _initSpeech();
  }

  Future<void> _initSpeech() async {
    _speechAvailable = await _speech.initialize(
      onStatus: (status) {
        if ((status == 'notListening' || status == 'done') && mounted) {
          setState(() {
            _isListening = false;
            if (_lastWords.isEmpty) _statusText = 'Tidak terdengar. Coba lagi.';
          });
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() {
            _isListening = false;
            _statusText = 'Gagal mendengar. Coba lagi.';
          });
        }
      },
    );
  }

  void _toggleExpand() {
    HapticFeedback.mediumImpact();
    setState(() => _isExpanded = !_isExpanded);

    if (_isExpanded) {
      _expandCtrl.forward();
      _tts.speak('Halo! Saya Tami. Mau ngapain? Ketuk dan tahan mikrofon lalu bicara.');
    } else {
      _expandCtrl.reverse();
      if (_isListening) _stopListening();
    }
  }

  void _startHoldNavigation() {
    HapticFeedback.heavyImpact();
    setState(() {
      _isListening = true;
      _statusText = 'Mau kemana?';
      _lastWords = '';
      _matchedLabel = null;
    });

    _tts.speak('Mau kemana? Bicarakan sekarang.');

    _startListening();
  }

  void _stopHoldNavigation() {
    _speech.stop();
    setState(() {
      _isListening = false;
      if (_lastWords.isEmpty) _statusText = 'Ketuk untuk bicara';
    });
  }

  Future<void> _startListening() async {
    if (!_speechAvailable) await _initSpeech();
    if (!_speechAvailable) {
      _tts.speak('Mikrofon tidak tersedia. Periksa izin aplikasi.');
      return;
    }

    HapticFeedback.heavyImpact();
    setState(() {
      _isListening = true;
      _statusText = 'Sedang mendengar...';
      _lastWords = '';
      _matchedLabel = null;
    });

    await _tts.stop();

    await _speech.listen(
      onResult: (result) {
        setState(() {
          _lastWords = result.recognizedWords.toLowerCase();
          _statusText = '"${result.recognizedWords}"';
        });
        if (result.finalResult) {
          _processCommand(result.recognizedWords);
        }
      },
      listenFor: const Duration(seconds: 8),
      pauseFor: const Duration(seconds: 2),
      localeId: 'id-ID',
      listenOptions: stt.SpeechListenOptions(
        partialResults: true,
        cancelOnError: false,
        listenMode: stt.ListenMode.confirmation,
      ),
    );
  }

  void _stopListening() {
    _speech.stop();
    setState(() {
      _isListening = false;
      if (_lastWords.isEmpty) _statusText = 'Ketuk untuk bicara';
    });
  }

  void _processCommand(String spoken) {
    if (spoken.trim().isEmpty) {
      _tts.speak('Tidak terdengar. Silakan coba lagi.');
      setState(() => _statusText = 'Tidak terdengar. Coba lagi.');
      return;
    }

    final lower = spoken.toLowerCase().trim();
    Map<String, dynamic>? bestMatch;
    int bestScore = 0;

    // Pass 1 — exact keyword match (longer = more specific)
    for (final cmd in _voiceCommands) {
      for (final kw in cmd['keywords'] as List<String>) {
        if (lower.contains(kw)) {
          final score = kw.length;
          if (score > bestScore) {
            bestScore = score;
            bestMatch = cmd;
          }
        }
      }
    }

    // Pass 2 — fuzzy Jaccard similarity jika tidak ada kecocokan langsung
    if (bestMatch == null) {
      double bestSim = 0;
      for (final cmd in _voiceCommands) {
        for (final kw in cmd['keywords'] as List<String>) {
          final sim = _similarity(lower, kw);
          if (sim > 0.62 && sim > bestSim) {
            bestSim = sim;
            bestMatch = cmd;
          }
        }
      }
    }

    if (bestMatch != null) {
      final action = bestMatch['action'] as String;
      final label = bestMatch['label'] as String;

      setState(() {
        _matchedLabel = label;
        _statusText = '✅ $label';
        _isListening = false;
      });

      HapticFeedback.lightImpact();
      _tts.speak(label);

      if (action != 'close') {
        Future.delayed(const Duration(milliseconds: 1100), () {
          if (mounted) {
            setState(() => _isExpanded = false);
            _expandCtrl.reverse();
          }
          widget.onCommand?.call(action, label);
        });
      } else {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            setState(() => _isExpanded = false);
            _expandCtrl.reverse();
          }
        });
      }
    } else {
      setState(() {
        _statusText = '❌ Tidak dikenali: "$spoken"';
        _isListening = false;
      });
      _tts.speak('Maaf, perintah tidak dikenali. Coba ucapkan lagi.');
    }
  }

  double _similarity(String a, String b) {
    if (a.isEmpty || b.isEmpty) return 0;
    final setA = a.split('').toSet();
    final setB = b.split('').toSet();
    final intersection = setA.intersection(setB).length;
    final union = setA.union(setB).length;
    return union == 0 ? 0 : intersection / union;
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _expandCtrl.dispose();
    _wateringCtrl.dispose();
    super.dispose();
  }

  /// Method untuk memicu animasi siram (dipanggil dari luar)
  void playWateringAnimation() {
    if (mounted) {
      setState(() => _isWatering = true);
      _wateringCtrl.forward().then((_) {
        if (mounted) {
          _wateringCtrl.reverse();
          setState(() => _isWatering = false);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 90,
      right: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── PANEL EKSPANSI ──
          SizeTransition(
            sizeFactor: _expandAnim,
            axisAlignment: 1.0,
            child: FadeTransition(
              opacity: _expandAnim,
              child: _buildPanel(),
            ),
          ),
          const SizedBox(height: 10),
          // ── MASKOT BUTTON ──
          _buildMascotButton(),
        ],
      ),
    );
  }

  Widget _buildMascotButton() {
    return GestureDetector(
      onTap: null, // Hapus toggle panel
      onTapDown: (_) => _startHoldNavigation(),
      onTapUp: (_) => _stopHoldNavigation(),
      onTapCancel: () => _stopHoldNavigation(),
      child: AnimatedBuilder(
        animation: Listenable.merge([_pulseAnim, _wateringAnim]),
        builder: (_, child) => Transform.scale(
          scale: _isListening ? _pulseAnim.value : _wateringAnim.value,
          child: child,
        ),
        child: Container(
          width: 66,
          height: 66,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: _isExpanded
                  ? [const Color(0xFF1B5E20), const Color(0xFF2E7D32)]
                  : [const Color(0xFF2E7D32), const Color(0xFF66BB6A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2E7D32).withOpacity(0.45),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // ── GAMBAR MASKOT ──
              ClipOval(
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Image.asset(
                    'assets/images/icons/maskot.png',
                    width: 54,
                    height: 54,
                    fit: BoxFit.contain,
                    // Fallback jika gambar gagal load
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.support_agent,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                ),
              ),
              // Indikator merah kecil ketika sedang mendengar
              if (_isListening)
                Positioned(
                  bottom: 5,
                  right: 5,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
              // Animasi tetes air saat menyiram
              if (_isWatering)
                ...List.generate(3, (index) => Positioned(
                  top: 10 + (index * 15.0),
                  right: 5 + (index * 10.0),
                  child: Transform.translate(
                    offset: Offset(
                      0,
                      _wateringAnim.value * (20 + index * 10),
                    ),
                    child: Icon(
                      Icons.water_drop,
                      color: Colors.blue[300],
                      size: 12 - index * 2,
                    ),
                  ),
                )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPanel() {
    return Container(
      width: 285,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.13),
            blurRadius: 22,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Header ──
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2E7D32), Color(0xFF66BB6A)],
              ),
              borderRadius:
                  BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                // Gambar maskot kecil di header
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: Image.asset(
                        'assets/images/icons/maskot.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.support_agent,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tami — Asisten Suara',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        'Ucapkan perintahmu',
                        style:
                            TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                // Tombol tutup
                GestureDetector(
                  onTap: _toggleExpand,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.25),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close,
                        color: Colors.white, size: 15),
                  ),
                ),
              ],
            ),
          ),

          // ── Status teks ──
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _isListening
                    ? const Color(0xFFE8F5E9)
                    : Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isListening
                      ? const Color(0xFF2E7D32)
                      : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  if (_isListening)
                    _WaveformIcon()
                  else
                    Icon(
                      _matchedLabel != null
                          ? Icons.check_circle
                          : Icons.mic_none,
                      color: _matchedLabel != null
                          ? const Color(0xFF2E7D32)
                          : Colors.grey,
                      size: 16,
                    ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _statusText,
                      style: TextStyle(
                        fontSize: 12,
                        color: _isListening
                            ? const Color(0xFF1B5E20)
                            : Colors.black87,
                        fontWeight: _isListening
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Tombol rekam (tahan) ──
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: GestureDetector(
              onTapDown: (_) => _startListening(),
              onTapUp: (_) => _stopListening(),
              onTapCancel: () => _stopListening(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 13),
                decoration: BoxDecoration(
                  color: _isListening
                      ? const Color(0xFFD32F2F)
                      : const Color(0xFF2E7D32),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _isListening ? Icons.stop : Icons.mic,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isListening
                          ? 'Lepas untuk berhenti'
                          : 'Tahan & Bicara',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Chip shortcut perintah ──
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: const [
                _CommandChip('Beranda', Icons.home),
                _CommandChip('Komunitas', Icons.people),
                _CommandChip('Produk', Icons.shopping_bag),
                _CommandChip('Video', Icons.play_circle),
                _CommandChip('Scan', Icons.camera_alt),
                _CommandChip('Alarm', Icons.alarm),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Animasi gelombang suara ──────────────────────────────────────────────────
class _WaveformIcon extends StatefulWidget {
  @override
  State<_WaveformIcon> createState() => _WaveformIconState();
}

class _WaveformIconState extends State<_WaveformIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          final h = 5.0 + (_ctrl.value * 9) * ((i + 1) % 3 + 0.4);
          return Container(
            width: 3,
            height: h.clamp(4.0, 14.0),
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: const Color(0xFF2E7D32),
              borderRadius: BorderRadius.circular(2),
            ),
          );
        }),
      ),
    );
  }
}

class _CommandChip extends StatelessWidget {
  final String label;
  final IconData icon;
  const _CommandChip(this.label, this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: const Color(0xFF2E7D32)),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: Color(0xFF2E7D32),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
