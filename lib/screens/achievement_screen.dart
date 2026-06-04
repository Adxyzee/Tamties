import 'package:flutter/material.dart';
import '../core/voice/voice_assistant.dart';
import '../core/haptic/haptic_helper.dart';

class AchievementScreen extends StatefulWidget {
  const AchievementScreen({super.key});

  @override
  State<AchievementScreen> createState() => _AchievementScreenState();
}

class _AchievementScreenState extends State<AchievementScreen> {
  final VoiceAssistant _voiceAssistant = VoiceAssistant();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _voiceAssistant.speak("Layar Pencapaian. Poin Anda nol.");
    });
  }

  void _simulateAchievement() {
    HapticFeedbackHelper.achievement();
    _voiceAssistant.speak("Selamat! Anda mendapatkan 50 poin.");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Semantics(
          header: true,
          child: const Text('Pencapaian'),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Semantics(
                label: 'Total poin',
                child: const Text(
                  '0 Poin',
                  style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 32),
              Semantics(
                button: true,
                label: 'Simulasi Dapat Poin',
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(64),
                  ),
                  onPressed: _simulateAchievement,
                  child: const Text('DAPAT POIN'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
