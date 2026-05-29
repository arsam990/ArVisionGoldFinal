
import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class GlassShell extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? glowColor;
  final double glowOpacity;

  const GlassShell({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 20,
    this.glowColor,
    this.glowOpacity = 0.18,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14.0, sigmaY: 14.0),
        child: Container(
          decoration: BoxDecoration(
            gradient: ARVisionTheme.glassGradient,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: ARVisionTheme.glassBorder, width: 1),
            boxShadow: [
              ARVisionTheme.dropShadow,
              if (glowColor != null)
                BoxShadow(
                  color: glowColor!.withOpacity(glowOpacity),
                  blurRadius: 40,
                  spreadRadius: 1,
                ),
            ],
          ),
          // Inner highlight via Stack overlay
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(radius),
                      border: Border.all(
                        color: ARVisionTheme.glassInnerHighlight,
                        width: 1,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(padding: padding, child: child),
            ],
          ),
        ),
      ),
    );
  }
}