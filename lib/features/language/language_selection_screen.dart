import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/providers/locale_provider.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/token_manager.dart';
import '../../core/widgets/app_logo.dart';
import '../admin/admin_dashboard_screen.dart';
import '../auth/login_screen.dart';
import '../main/main_screen.dart';

class LanguageSelectionScreen extends StatefulWidget {
  final bool isFromSettings;

  const LanguageSelectionScreen({
    super.key,
    this.isFromSettings = false,
  });

  @override
  State<LanguageSelectionScreen> createState() => _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  late String _selectedLanguageCode;

  @override
  void initState() {
    super.initState();
    // Default to currently loaded or detected locale
    final localeProvider = Provider.of<LocaleProvider>(context, listen: false);
    _selectedLanguageCode = localeProvider.locale.languageCode;
  }

  void _onLanguageSelected(String langCode) {
    if (_selectedLanguageCode == langCode) return;
    SoundService().playTap();
    setState(() {
      _selectedLanguageCode = langCode;
    });
    // Live preview update
    context.read<LocaleProvider>().setLanguage(langCode);
  }

  Future<void> _handleContinue() async {
    SoundService().playTap();
    final localeProvider = context.read<LocaleProvider>();
    await localeProvider.setLanguage(_selectedLanguageCode);

    if (!mounted) return;

    if (widget.isFromSettings) {
      Navigator.pop(context);
    } else {
      // Check auth status
      final isLoggedIn = await TokenManager.isLoggedIn();
      final role = (await TokenManager.getRole() ?? '').toLowerCase();

      if (!mounted) return;

      if (isLoggedIn) {
        if (role == 'admin') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const MainScreen()),
          );
        }
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final isArabic = _selectedLanguageCode == 'ar';

    return Scaffold(
      backgroundColor: AppTheme.backgroundBlack,
      appBar: widget.isFromSettings
          ? AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textWhite, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            )
          : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 1),

              // Logo & Aura
              Center(
                child: Hero(
                  tag: 'app_logo',
                  child: AppLogo.hero(size: 110),
                ),
              ),
              const SizedBox(height: 28),

              // Title
              Text(
                locale.translate('Choose App Language'),
                textAlign: TextAlign.center,
                style: GoogleFonts.oswald(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textWhite,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 10),

              // Subtitle
              Text(
                locale.translate('Select your preferred language to continue'),
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: AppTheme.textMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 40),

              // Language Cards
              _buildLanguageCard(
                langCode: 'ar',
                title: 'العربية',
                subtitle: 'Arabic',
                icon: '🇸🇦',
                badgeText: 'اللغة الموصى بها',
                isSelected: isArabic,
              ),
              const SizedBox(height: 16),

              _buildLanguageCard(
                langCode: 'en',
                title: 'English',
                subtitle: 'الإنجليزية',
                icon: '🇬🇧',
                badgeText: 'Default',
                isSelected: !isArabic,
              ),

              const SizedBox(height: 18),
              Center(
                child: Text(
                  locale.translate('You can change this anytime from settings.'),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.white38,
                  ),
                ),
              ),

              const Spacer(flex: 2),

              // Continue Button
              ElevatedButton(
                onPressed: _handleContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: AppTheme.backgroundBlack,
                  elevation: 6,
                  shadowColor: AppTheme.primaryGreen.withValues(alpha: 0.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 18),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      locale.translate('Continue'),
                      style: GoogleFonts.oswald(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      isArabic ? Icons.arrow_back : Icons.arrow_forward,
                      size: 24,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageCard({
    required String langCode,
    required String title,
    required String subtitle,
    required String icon,
    required String badgeText,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () => _onLanguageSelected(langCode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryGreen.withValues(alpha: 0.12)
              : AppTheme.surfaceCharcoal,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppTheme.primaryGreen : Colors.white12,
            width: isSelected ? 2.2 : 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.22),
                    blurRadius: 18,
                    spreadRadius: 1,
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: Row(
          children: [
            // Flag / Icon Container
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primaryGreen.withValues(alpha: 0.25)
                    : Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? AppTheme.primaryGreen : Colors.transparent,
                  width: 1.2,
                ),
              ),
              child: Text(
                icon,
                style: const TextStyle(fontSize: 26),
              ),
            ),
            const SizedBox(width: 16),

            // Title & Subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? AppTheme.primaryGreen : AppTheme.textWhite,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),

            // Radio / Check Indicator
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? AppTheme.primaryGreen : Colors.transparent,
                border: Border.all(
                  color: isSelected ? AppTheme.primaryGreen : Colors.white24,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(
                      Icons.check,
                      color: AppTheme.backgroundBlack,
                      size: 18,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
