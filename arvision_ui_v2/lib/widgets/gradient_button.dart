
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final double height;
  final bool massive;

  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 54,
    this.massive = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: massive ? 72 : height,
        decoration: BoxDecoration(
          gradient: ARVisionTheme.primaryButtonGradient,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withOpacity(0.18),
            width: 1,
          ),
          boxShadow: [
            const BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.55),
              blurRadius: 60,
              offset: Offset(0, 24),
            ),
            BoxShadow(
              color: ARVisionTheme.neonCyan.withOpacity(0.35),
              blurRadius: 30,
              spreadRadius: -5,
            ),
            BoxShadow(
              color: ARVisionTheme.neonGold.withOpacity(0.25),
              blurRadius: 40,
              spreadRadius: -8,
            ),
          ],
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: Colors.black, size: massive ? 26 : 20),
                const SizedBox(width: 10),
              ],
              Text(
                label,
                style: TextStyle(
                  color: Colors.black,
                  fontSize: massive ? 20 : 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: massive ? 2.0 : 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}