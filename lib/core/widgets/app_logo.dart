import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

class AppLogo extends StatelessWidget {
  final double size;
  final double? width;
  final double? height;
  final double borderRadius;
  final bool showGlow;
  final bool showBorder;
  final Color? borderColor;
  final BoxFit fit;

  const AppLogo({
    super.key,
    this.size = 80,
    this.width,
    this.height,
    this.borderRadius = 18,
    this.showGlow = true,
    this.showBorder = true,
    this.borderColor,
    this.fit = BoxFit.cover,
  });

  /// Factory for app bars or compact headers
  factory AppLogo.compact({
    double size = 36,
    bool showGlow = false,
    double borderRadius = 8,
  }) {
    return AppLogo(
      size: size,
      borderRadius: borderRadius,
      showGlow: showGlow,
      showBorder: true,
      borderColor: AppTheme.primaryGreen.withValues(alpha: 0.6),
    );
  }

  /// Factory for login / register hero placement
  factory AppLogo.hero({
    double size = 100,
  }) {
    return AppLogo(
      size: size,
      borderRadius: 22,
      showGlow: true,
      showBorder: true,
      borderColor: AppTheme.primaryGreen,
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveWidth = width ?? size;
    final effectiveHeight = height ?? size;
    final borderCol = borderColor ?? AppTheme.primaryGreen;

    return Container(
      width: effectiveWidth,
      height: effectiveHeight,
      decoration: BoxDecoration(
        color: AppTheme.surfaceCharcoal,
        borderRadius: BorderRadius.circular(borderRadius),
        border: showBorder ? Border.all(color: borderCol, width: 2) : null,
        boxShadow: showGlow
            ? [
                BoxShadow(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.25),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - (showBorder ? 2 : 0)),
        child: Image.asset(
          'assets/images/app_logo.png',
          width: effectiveWidth,
          height: effectiveHeight,
          fit: fit,
          errorBuilder: (context, error, stackTrace) {
            // Fallback to logo.png or text if needed
            return Image.asset(
              'assets/images/logo.png',
              width: effectiveWidth,
              height: effectiveHeight,
              fit: fit,
              errorBuilder: (_, __, ___) => Container(
                color: AppTheme.surfaceCharcoal,
                alignment: Alignment.center,
                child: Text(
                  'FUTBALLA',
                  style: GoogleFonts.oswald(
                    color: AppTheme.primaryGreen,
                    fontSize: effectiveWidth * 0.2,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
