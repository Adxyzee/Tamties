import 'package:vibration/vibration.dart';

class HapticFeedbackHelper {
  static Future<bool> _hasVibrator() async {
    return await Vibration.hasVibrator() ?? false;
  }

  static Future<bool> _hasCustomVibrationsSupport() async {
    return await Vibration.hasCustomVibrationsSupport() ?? false;
  }

  // Success - tombol berhasil ditekan: Short burst (50ms)
  static Future<void> success() async {
    if (await _hasVibrator()) {
      if (await _hasCustomVibrationsSupport()) {
        Vibration.vibrate(duration: 50);
      } else {
        Vibration.vibrate();
      }
    }
  }

  // Error - salah pencet / gagal scan: Double burst (50ms, pause 50ms, 50ms)
  static Future<void> error() async {
    if (await _hasVibrator()) {
      if (await _hasCustomVibrationsSupport()) {
        Vibration.vibrate(pattern: [0, 50, 50, 50]);
      } else {
        Vibration.vibrate();
      }
    }
  }

  // Scan Complete - deteksi tanaman selesai
  static Future<void> scanComplete() async {
    if (await _hasVibrator()) {
      if (await _hasCustomVibrationsSupport()) {
        Vibration.vibrate(pattern: [0, 50, 100, 50, 100, 50]);
      } else {
        Vibration.vibrate();
      }
    }
  }

  // Alarm - menyiram tanaman
  static Future<void> alarm() async {
    if (await _hasVibrator()) {
      if (await _hasCustomVibrationsSupport()) {
        Vibration.vibrate(pattern: [0, 200, 100, 200, 100, 200]);
      } else {
        Vibration.vibrate();
      }
    }
  }

  // Achievement Unlocked - dapat poin
  static Future<void> achievement() async {
    if (await _hasVibrator()) {
      if (await _hasCustomVibrationsSupport()) {
        Vibration.vibrate(pattern: [0, 100, 50, 100, 50, 200]);
      } else {
        Vibration.vibrate();
      }
    }
  }
}
