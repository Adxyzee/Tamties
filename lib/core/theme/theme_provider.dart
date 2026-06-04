import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'accessibility_theme.dart';

class ThemeProvider extends ChangeNotifier {
  static const String _highContrastKey = 'high_contrast_enabled';
  
  bool _isHighContrast = false;
  late ThemeData _currentTheme;

  ThemeProvider() {
    _currentTheme = ThemeData.light(); // Default theme
    _loadThemePreference();
  }

  bool get isHighContrast => _isHighContrast;
  ThemeData get currentTheme => _currentTheme;

  Future<void> _loadThemePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isHighContrast = prefs.getBool(_highContrastKey) ?? false;
      _updateTheme();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading theme preference: $e');
    }
  }

  Future<void> setHighContrast(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_highContrastKey, enabled);
      _isHighContrast = enabled;
      _updateTheme();
      notifyListeners();
    } catch (e) {
      debugPrint('Error saving theme preference: $e');
    }
  }

  void _updateTheme() {
    if (_isHighContrast) {
      _currentTheme = AccessibilityTheme.highContrastTheme;
    } else {
      _currentTheme = ThemeData.light(); // Default light theme
    }
  }

  Future<void> toggleHighContrast() async {
    await setHighContrast(!_isHighContrast);
  }
}
