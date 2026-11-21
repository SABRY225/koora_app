import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../network/api_service.dart';
import '../providers/locale_provider.dart';
import '../theme/app_theme.dart';

class AppFeedback {
  /// Shows a styled success notification
  static void showSuccess(BuildContext context, String message, {Duration? duration}) {
    if (!context.mounted) return;
    final localeProvider = Provider.of<LocaleProvider>(context, listen: false);
    final isArabic = localeProvider.locale.languageCode == 'ar';
    final translated = localeProvider.translate(message);

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1B2E1E),
        elevation: 6,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppTheme.primaryGreen, width: 1.2),
        ),
        duration: duration ?? const Duration(seconds: 3),
        content: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: AppTheme.primaryGreen,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                translated,
                style: GoogleFonts.inter(
                  color: AppTheme.textWhite,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Shows a styled error notification with automatic error translation
  static void showError(
    BuildContext context,
    dynamic error, {
    String? fallbackMessage,
    Duration? duration,
  }) {
    if (!context.mounted) return;
    final localeProvider = Provider.of<LocaleProvider>(context, listen: false);
    final isArabic = localeProvider.locale.languageCode == 'ar';

    final message = _resolveErrorMessage(error, localeProvider, fallbackMessage);

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF2C1517),
        elevation: 6,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppTheme.errorRed, width: 1.2),
        ),
        duration: duration ?? const Duration(seconds: 4),
        content: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppTheme.errorRed,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.inter(
                  color: AppTheme.textWhite,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Shows an informational notification
  static void showInfo(BuildContext context, String message, {Duration? duration}) {
    if (!context.mounted) return;
    final localeProvider = Provider.of<LocaleProvider>(context, listen: false);
    final isArabic = localeProvider.locale.languageCode == 'ar';
    final translated = localeProvider.translate(message);

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.surfaceCharcoal,
        elevation: 6,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppTheme.goldAccent, width: 1),
        ),
        duration: duration ?? const Duration(seconds: 3),
        content: Row(
          children: [
            const Icon(
              Icons.info_outline_rounded,
              color: AppTheme.goldAccent,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                translated,
                style: GoogleFonts.inter(
                  color: AppTheme.textWhite,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Extracts and translates error message based on error code or message
  static String _resolveErrorMessage(
    dynamic error,
    LocaleProvider localeProvider,
    String? fallbackMessage,
  ) {
    if (error == null && fallbackMessage != null) {
      return localeProvider.translate(fallbackMessage);
    }

    String? code;
    String rawMessage = '';

    if (error is ApiException) {
      code = error.code;
      rawMessage = error.message;
    } else if (error is Exception) {
      rawMessage = error.toString().replaceAll('Exception: ', '').trim();
    } else if (error is String) {
      rawMessage = error.replaceAll('Exception: ', '').trim();
    } else {
      rawMessage = error.toString();
    }

    // 1. Check code translation
    if (code != null && code.isNotEmpty) {
      final codeTranslation = localeProvider.translate(code);
      if (codeTranslation != code) {
        return codeTranslation;
      }
    }

    // 2. Check direct rawMessage translation
    if (rawMessage.isNotEmpty) {
      final msgTranslation = localeProvider.translate(rawMessage);
      if (msgTranslation != rawMessage) {
        return msgTranslation;
      }

      // Check common substrings
      if (rawMessage.contains('SocketException') || rawMessage.contains('No internet connection')) {
        return localeProvider.translate('NETWORK_ERROR');
      }
      if (rawMessage.contains('TimeoutException') || rawMessage.contains('timed out')) {
        return localeProvider.translate('TIMEOUT');
      }
      if (rawMessage.contains('401') || rawMessage.contains('Unauthorized')) {
        return localeProvider.translate('UNAUTHORIZED');
      }
      if (rawMessage.contains('Insufficient') || rawMessage.contains('balance')) {
        return localeProvider.translate('INSUFFICIENT_FUNDS');
      }
      return rawMessage;
    }

    return localeProvider.translate(fallbackMessage ?? 'An unexpected error occurred');
  }
}
