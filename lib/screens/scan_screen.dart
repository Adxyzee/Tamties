import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/community_service.dart';
import '../models/scan_quota.dart';
import '../services/plantnet_service.dart';
import '../services/perenual_service.dart';
import '../services/gemini_service.dart';
import '../services/rate_limiter.dart';
import '../core/voice/voice_assistant.dart';
import '../core/haptic/haptic_helper.dart';
import '../widgets/main_scaffold.dart';
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final VoiceAssistant _voiceAssistant = VoiceAssistant();
  final ImagePicker _picker = ImagePicker();
  final RateLimiter _rateLimiter = RateLimiter();

  File? _image;
  bool _isDetecting = false;
  bool _isAiLoading = false;
  String _detectionResult = '';
  String _aiExplanation = '';
  Map<String, dynamic>? _perenualData;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _voiceAssistant.speak(
          'Layar Identifikasi. Pilih tombol Ambil Foto atau Unggah Gambar dari galeri.');
    });
  }

  void _showQuotaDeniedDialog(ScanQuota quota) {
    final isNoAccess = !quota.scanEnabled;
    final isQuotaEmpty = quota.scanEnabled && quota.remainingQuota <= 0;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: Icon(
          isNoAccess ? Icons.lock_outline : Icons.info_outline,
          color: Colors.red.shade400,
          size: 48,
        ),
        title: Text(
          isNoAccess ? 'Akses Scan Belum Tersedia' : 'Kuota Scan Habis',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isNoAccess
                  ? 'Fitur scan tanaman belum diaktifkan untuk akun Anda.'
                  : 'Kuota scan Anda sudah habis (${quota.usedQuota}/${quota.totalQuota}).',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Column(
                children: [
                  Icon(Icons.support_agent, color: Color(0xFF2E7D32), size: 28),
                  SizedBox(height: 8),
                  Text(
                    'Hubungi Admin Tamties',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2E7D32),
                      fontSize: 15,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'untuk mengaktifkan akses scan\natau reset kuota Anda',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Mengerti'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    HapticFeedbackHelper.success();
    try {
      final XFile? pickedFile = await _picker.pickImage(source: source);
      if (pickedFile != null) {
        setState(() {
          _image = File(pickedFile.path);
          _detectionResult = '';
          _aiExplanation = '';
          _perenualData = null;
          _isAiLoading = false;
        });
        await _processImage();
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
      HapticFeedbackHelper.error();
    }
  }

  Future<void> _processImage() async {
    if (_image == null) return;

    // Cek scan quota user dari Firestore
    final authService = context.read<AuthService>();
    final userId = authService.currentUser?.id;
    if (userId != null) {
      final communityService = CommunityService();
      final quota = await communityService.getScanQuota(userId);
      if (!quota.canScan) {
        if (mounted) {
          _showQuotaDeniedDialog(quota);
        }
        return;
      }
      // Langsung kurangi kuota SEBELUM API call agar tidak bisa scan berkali-kali
      final success = await communityService.incrementScanUsage(userId);
      if (!success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gagal mengupdate kuota scan. Silakan coba lagi.'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }
      // Tunggu sebentar untuk memastikan Firestore update tercommit
      await Future.delayed(const Duration(milliseconds: 300));
    }

    // Rate limit: cek sebelum call PlantNet
    final plantnetLimit = await _rateLimiter.checkLimit('scan_plantnet');
    if (!plantnetLimit.allowed) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(plantnetLimit.message ?? 'Terlalu banyak scan. Tunggu sebentar.'),
            backgroundColor: Colors.orange.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    setState(() {
      _isDetecting = true;
      _detectionResult = '';
      _aiExplanation = '';
    });
    await _voiceAssistant.speak('Menganalisis tanaman. Mohon tunggu...');

    final result = await PlantNetService.identifyPlant(_image!.path);

    // Catat API usage
    if (userId != null) {
      final communityService = CommunityService();
      await communityService.trackApiUsage('plantnet');
    }

    setState(() => _isDetecting = false);

    if (result != null &&
        result['results'] != null &&
        (result['results'] as List).isNotEmpty) {
      final bestMatch = result['results'][0];
      final species = bestMatch['species'];
      final scientificName =
          species['scientificNameWithoutAuthor'] as String? ?? '';
      final commonNames = species['commonNames'] as List<dynamic>?;

      String nameToDisplay = scientificName;
      if (commonNames != null && commonNames.isNotEmpty) {
        nameToDisplay = commonNames[0].toString();
      }

      setState(() {
        _detectionResult = nameToDisplay;
        _isAiLoading = true;
      });

      final perenualResult =
          await PerenualService.searchPlantFullDetails(scientificName);

      // Rate limit: cek sebelum call Gemini
      String? aiExplanation;
      final geminiLimit = await _rateLimiter.checkLimit('scan_gemini');
      if (geminiLimit.allowed) {
        aiExplanation = await GeminiService.getPlantExplanation(
          nameToDisplay,
          perenualResult ?? {'scientific_name': scientificName},
        );
      } else {
        aiExplanation =
            'Penjelasan AI sementara tidak tersedia. Silakan coba lagi dalam beberapa saat.';
      }

      HapticFeedbackHelper.scanComplete();

      setState(() {
        _perenualData = perenualResult;
        _aiExplanation = aiExplanation ??
            'Maaf, penjelasan AI tidak tersedia saat ini. Silakan coba beberapa saat lagi.';
        _isAiLoading = false;
      });

      if (_aiExplanation.isNotEmpty) {
        await _voiceAssistant.speak(
            'Deteksi berhasil. Ini adalah $nameToDisplay. $_aiExplanation');
      }
    } else {
      HapticFeedbackHelper.error();
      setState(() {
        _detectionResult = 'Gagal mendeteksi tanaman.';
        _aiExplanation =
            'Maaf, tanaman tidak dikenali. Silakan coba foto lain dengan pencahayaan yang lebih baik.';
        _perenualData = null;
        _isAiLoading = false;
      });
      await _voiceAssistant.speak(
          'Maaf, tanaman tidak dikenali. Silakan coba foto lain.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainScaffold(
      showBackButton: true,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── PREVIEW FOTO ───────────────────────────────────────────────
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 280,
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  border: Border.all(color: Colors.black12, width: 1.5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: _image != null
                    ? Image.file(_image!, fit: BoxFit.cover)
                    : const Center(
                        child: Icon(Icons.image_outlined,
                            size: 80, color: Colors.black26),
                      ),
              ),
            ),
            const SizedBox(height: 24),

            // ── LOADING DETEKSI ───────────────────────────────────────────
            if (_isDetecting)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: [
                    CircularProgressIndicator(color: Color(0xFF2E7D32)),
                    SizedBox(height: 12),
                    Text('Mendeteksi tanaman...',
                        style:
                            TextStyle(color: Colors.black54, fontSize: 15)),
                  ],
                ),
              ),

            // ── HASIL ─────────────────────────────────────────────────────
            if (!_isDetecting && _detectionResult.isNotEmpty) ...[
              // Nama tanaman
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 14),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  _detectionResult,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 16),

              // Kartu analisis AI — teks penuh tidak kepotong
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: Colors.green.shade100, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.auto_awesome,
                            color: Colors.green.shade600, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          'Hasil Analisis AI',
                          style: TextStyle(
                            color: Colors.green.shade800,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (_isAiLoading) ...[
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.green.shade600,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Divider(color: Colors.green.shade50, thickness: 1.5),
                    const SizedBox(height: 8),
                    _isAiLoading
                        ? Padding(
                            padding:
                                const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              'Sedang menyusun penjelasan terbaik...',
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontStyle: FontStyle.italic,
                                fontSize: 15,
                              ),
                            ),
                          )
                        // Teks tampil penuh — softWrap:true, overflow:visible
                        : Text(
                            _aiExplanation,
                            style: const TextStyle(
                              color: Colors.black87,
                              fontSize: 15.5,
                              height: 1.75,
                            ),
                            softWrap: true,
                            overflow: TextOverflow.visible,
                            textAlign: TextAlign.justify,
                          ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
            ],

            // ── TOMBOL KAMERA ─────────────────────────────────────────────
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(60),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.camera_alt, size: 28),
              label: const Text('AMBIL FOTO',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              onPressed: (_isDetecting || _isAiLoading)
                  ? null
                  : () => _pickImage(ImageSource.camera),
            ),
            const SizedBox(height: 12),

            // ── TOMBOL GALERI ─────────────────────────────────────────────
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.black,
                minimumSize: const Size.fromHeight(60),
                side: const BorderSide(color: Colors.black, width: 2),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.photo_library, size: 28),
              label: const Text('UNGGAH GAMBAR',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              onPressed: (_isDetecting || _isAiLoading)
                  ? null
                  : () => _pickImage(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
  }
}
