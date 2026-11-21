import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

class ClubBadge extends StatelessWidget {
  final String teamName;
  final String logoUrl;
  final double radius;
  final bool showGlow;

  const ClubBadge({
    super.key,
    required this.teamName,
    required this.logoUrl,
    this.radius = 24.0,
    this.showGlow = false,
  });

  String _getInitials(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return 'FC';
    final parts = clean.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return clean.length >= 2 ? clean.substring(0, 2).toUpperCase() : clean.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final diameter = radius * 2;
    final initials = _getInitials(teamName);
    final isValidUrl = logoUrl.trim().startsWith('http://') || logoUrl.trim().startsWith('https://');

    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppTheme.surfaceCharcoal,
        border: Border.all(color: Colors.white24, width: 1.5),
        boxShadow: showGlow
            ? [
                BoxShadow(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.35),
                  blurRadius: 12,
                  spreadRadius: 2,
                )
              ]
            : null,
      ),
      child: ClipOval(
        child: isValidUrl
            ? Image.network(
                logoUrl,
                width: diameter,
                height: diameter,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => _buildFallback(initials),
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return _buildFallback(initials);
                },
              )
            : _buildFallback(initials),
      ),
    );
  }

  Widget _buildFallback(String initials) {
    return Container(
      color: const Color(0xFF242731),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: GoogleFonts.oswald(
          fontSize: radius * 0.7,
          fontWeight: FontWeight.bold,
          color: AppTheme.textWhite,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
