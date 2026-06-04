import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/voice_input_service.dart';

/// Tombol voice input untuk TextField/TextFormField.
/// Cukup tambahkan di suffixIcon atau sebagai overlay.
class VoiceInputButton extends StatefulWidget {
  final TextEditingController controller;
  final String? prompt;
  final VoidCallback? onComplete;
  final bool showMicIcon;

  const VoiceInputButton({
    super.key,
    required this.controller,
    this.prompt,
    this.onComplete,
    this.showMicIcon = true,
  });

  @override
  State<VoiceInputButton> createState() => _VoiceInputButtonState();
}

class _VoiceInputButtonState extends State<VoiceInputButton>
    with TickerProviderStateMixin {
  final VoiceInputService _voice = VoiceInputService();
  bool _isListening = false;

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _startVoiceInput() async {
    if (_isListening) {
      _voice.stopListening();
      setState(() => _isListening = false);
      return;
    }

    setState(() => _isListening = true);
    HapticFeedback.lightImpact();

    final result = await _voice.startListening(
      prompt: widget.prompt ?? 'Silakan bicara untuk input',
      timeout: const Duration(seconds: 8),
    );

    setState(() => _isListening = false);

    if (result != null && result.isNotEmpty) {
      widget.controller.text = result;
      widget.controller.selection = TextSelection.fromPosition(
        TextPosition(offset: result.length),
      );
      widget.onComplete?.call();
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _isListening ? _pulseAnim : const AlwaysStoppedAnimation(1.0),
      builder: (_, child) => Transform.scale(
        scale: _isListening ? _pulseAnim.value : 1.0,
        child: child,
      ),
      child: IconButton(
        icon: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              _isListening ? Icons.stop : Icons.mic,
              color: _isListening ? Colors.red : Theme.of(context).primaryColor,
              size: 20,
            ),
            if (_isListening)
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1),
                  ),
                ),
              ),
          ],
        ),
        onPressed: _startVoiceInput,
        tooltip: _isListening ? 'Stop' : 'Voice Input',
      ),
    );
  }
}

/// Extension untuk menambahkan voice input ke TextField
extension VoiceInputExtension on TextEditingController {
  Widget voiceInputButton({
    String? prompt,
    VoidCallback? onComplete,
  }) {
    return VoiceInputButton(
      controller: this,
      prompt: prompt,
      onComplete: onComplete,
    );
  }
}
