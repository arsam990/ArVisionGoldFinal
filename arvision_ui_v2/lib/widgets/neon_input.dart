
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class NeonInput extends StatefulWidget {
  final String label;
  final IconData icon;
  final bool obscure;
  final TextEditingController? controller;

  const NeonInput({
    super.key,
    required this.label,
    required this.icon,
    this.obscure = false,
    this.controller,
  });

  @override
  State<NeonInput> createState() => _NeonInputState();
}

class _NeonInputState extends State<NeonInput> {
  final FocusNode _focus = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() => _focused = _focus.hasFocus));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: ARVisionTheme.glassGradient,
        border: Border.all(
          color: _focused
              ? ARVisionTheme.neonCyan.withOpacity(0.9)
              : ARVisionTheme.glassBorder,
          width: _focused ? 1.5 : 1,
        ),
        boxShadow: _focused
            ? [
                BoxShadow(
                  color: ARVisionTheme.neonCyan.withOpacity(0.35),
                  blurRadius: 22,
                  spreadRadius: 1,
                ),
                BoxShadow(
                  color: ARVisionTheme.neonGold.withOpacity(0.18),
                  blurRadius: 30,
                  spreadRadius: -2,
                ),
              ]
            : [ARVisionTheme.dropShadow],
      ),
      child: TextField(
        controller: widget.controller,
        focusNode: _focus,
        obscureText: widget.obscure,
        style: const TextStyle(color: ARVisionTheme.inkPrimary, fontSize: 15),
        decoration: InputDecoration(
          prefixIcon: Icon(widget.icon,
              color: _focused ? ARVisionTheme.neonCyan : ARVisionTheme.inkMuted),
          labelText: widget.label,
          labelStyle: const TextStyle(color: ARVisionTheme.inkMuted),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
        ),
      ),
    );
  }
}