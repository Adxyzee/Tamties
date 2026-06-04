import 'package:flutter/material.dart';
import '../services/accessibility_tts_service.dart';

/// Wrapper widget: ketika user men-tap child widget,
/// text [label] akan dibacakan via TTS (jika mode aksesibilitas aktif).
///
/// Contoh pemakaian:
/// ```dart
/// TtsTapWrapper(
///   label: 'Tombol Gabung Komunitas',
///   onTap: () => _joinCommunity(),
///   child: ElevatedButton(...),
/// )
/// ```
///
/// Untuk teks biasa (InkWell / GestureDetector), cukup bungkus:
/// ```dart
/// TtsTapWrapper(
///   label: teks,
///   child: Text(teks),
/// )
/// ```
class TtsTapWrapper extends StatelessWidget {
  final Widget child;

  /// Teks yang akan dibacakan saat widget ini di-tap.
  final String label;

  /// Callback opsional — jika ada, akan dipanggil setelah TTS diputar.
  final VoidCallback? onTap;

  /// Apakah ini merupakan tombol navigasi (navigates to another screen).
  final bool isButton;

  const TtsTapWrapper({
    super.key,
    required this.label,
    required this.child,
    this.onTap,
    this.isButton = false,
  });

  @override
  Widget build(BuildContext context) {
    final tts = AccessibilityTtsService();

    // Jika tidak ada onTap, cukup deteksi tap saja untuk TTS
    if (onTap == null) {
      return GestureDetector(
        onTap: () => tts.speak(label),
        behavior: HitTestBehavior.translucent,
        child: child,
      );
    }

    // Jika ada onTap, panggil TTS lalu jalankan callback
    return GestureDetector(
      onTap: () {
        tts.speak(label);
        onTap!();
      },
      behavior: HitTestBehavior.translucent,
      child: child,
    );
  }
}

/// Extension agar GestureDetector/InkWell bisa langsung memanggil TTS
/// tanpa perlu bungkus manual.
extension TtsTapExtension on Widget {
  Widget withTtsLabel(String label, {VoidCallback? onTap}) {
    return TtsTapWrapper(label: label, onTap: onTap, child: this);
  }
}
