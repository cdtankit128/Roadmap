import 'package:flutter/material.dart';
import '../theme/duebits_theme.dart';

class AppFooter extends StatelessWidget {
  const AppFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: DuebitsColors.border, width: 1),
        ),
      ),
      child: Center(
        child: RichText(
          text: TextSpan(
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: DuebitsColors.textDim,
              letterSpacing: 0.2,
            ),
            children: [
              const TextSpan(text: 'Built for '),
              WidgetSpan(
                child: ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    colors: [DuebitsColors.greenPri, DuebitsColors.purple],
                  ).createShader(bounds),
                  child: const Text(
                    'Ankit Kumar',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const TextSpan(
                text:
                    ' · Java Spring Boot → Remote Internship → Job · March 2026 · You\'ve got this 🚀',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
