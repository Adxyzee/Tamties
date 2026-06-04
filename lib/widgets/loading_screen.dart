import 'package:flutter/material.dart';

class BouncingDotsLoader extends StatefulWidget {
  final Color color;
  final double size;

  const BouncingDotsLoader({
    super.key,
    this.color = const Color(0xFF2E7D32),
    this.size = 12.0,
  });

  @override
  State<BouncingDotsLoader> createState() => _BouncingDotsLoaderState();
}

class _BouncingDotsLoaderState extends State<BouncingDotsLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) {
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final delay = index * 0.2;
            final value = (index == 0) 
                ? Curves.easeInOut.transform((_controller.value + 0.0) % 1.0)
                : (index == 1)
                    ? Curves.easeInOut.transform((_controller.value + 0.2) % 1.0)
                    : Curves.easeInOut.transform((_controller.value + 0.4) % 1.0);
            
            // Simulating bouncing effect
            double translation = 0;
            if (value < 0.5) {
              translation = -10 * (value * 2);
            } else {
              translation = -10 * ((1 - value) * 2);
            }

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Transform.translate(
                offset: Offset(0, translation),
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    color: widget.color,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}

class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo
            Image.asset(
              'assets/images/icons/Logoapk.png',
              width: 150,
              height: 150,
              errorBuilder: (context, error, stackTrace) => const Text(
                'Tamties',
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E7D32),
                  fontStyle: FontStyle.italic,
                  fontFamily: 'Georgia', // Cursive fallback
                ),
              ),
            ),
            const SizedBox(height: 40),
            // Animated Dots
            const BouncingDotsLoader(size: 15),
          ],
        ),
      ),
    );
  }
}
