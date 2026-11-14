import 'dart:ui';
import 'package:flutter/material.dart';

const Color colorTopDark = Color(0xFFD6C5BE);
const Color colorLightPeach = Color(0xFFFAEEEA);
const Color colorWarmGray = Color(0xFF7A7573);
const Color colorSoftPeach = Color(0xFFFBB7A0);
const Color colorDarkBrown = Color(0xFF634840);
const Color colorGold = Color(0xFFE5B80B);

class AppBackground extends StatelessWidget {
  final Widget child;
  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colorTopDark, colorLightPeach, colorSoftPeach],
          stops: [0.0, 0.4, 1.0],
        ),
      ),
      child: child,
    );
  }
}

Widget buildGlassCard({
  required Widget child,
  EdgeInsetsGeometry? margin,
  EdgeInsetsGeometry? padding,
  double radius = 28,
}) {
  return Container(
    margin: margin,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: Colors.white.withAlpha((0.6 * 255).toInt()),
        width: 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: colorDarkBrown.withAlpha((0.08 * 255).toInt()),
          blurRadius: 24,
          spreadRadius: -2,
          offset: const Offset(0, 10),
        )
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.white.withAlpha((0.6 * 255).toInt()),
                Colors.white.withAlpha((0.2 * 255).toInt()),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: child,
        ),
      ),
    ),
  );
}

Widget buildGlassTextField({
  TextEditingController? controller,
  required String hint,
  IconData? icon,
  bool isPassword = false,
  int maxLines = 1,
  TextInputType? type,
  ValueChanged<String>? onChanged,
  String? initialValue,
}) {
  return Container(
    decoration: BoxDecoration(
      color: Colors.white.withAlpha((0.4 * 255).toInt()),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: Colors.white.withAlpha((0.8 * 255).toInt()),
        width: 1,
      ),
    ),
    child: TextFormField(
      controller: controller,
      initialValue: initialValue,
      obscureText: isPassword,
      maxLines: maxLines,
      keyboardType: type,
      onChanged: onChanged,
      style: const TextStyle(color: colorDarkBrown, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: colorWarmGray.withAlpha((0.8 * 255).toInt()),
          fontSize: 14,
        ),
        prefixIcon: icon != null ? Icon(icon, color: colorDarkBrown) : null,
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
    ),
  );
}