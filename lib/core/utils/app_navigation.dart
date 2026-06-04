import 'package:flutter/material.dart';
import '../../widgets/loading_screen.dart';

class AppNavigation {
  static Future<void> navigateWithLoading(BuildContext context, String routeName, {Object? arguments, bool isReplacement = false}) async {
    // Tampilkan loading screen
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const LoadingPage()),
    );

    // Tunggu sebentar untuk animasi
    await Future.delayed(const Duration(milliseconds: 1500));

    if (context.mounted) {
      // Hapus loading screen
      Navigator.of(context).pop();

      // Pindah ke halaman tujuan
      if (isReplacement) {
        Navigator.of(context).pushReplacementNamed(routeName, arguments: arguments);
      } else {
        Navigator.of(context).pushNamed(routeName, arguments: arguments);
      }
    }
  }
}
