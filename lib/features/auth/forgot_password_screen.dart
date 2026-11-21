import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/providers/auth_provider.dart';
import '../../core/providers/locale_provider.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/app_feedback.dart';
import '../../core/widgets/app_logo.dart';
import '../language/language_selection_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String? initialEmail;

  const ForgotPasswordScreen({super.key, this.initialEmail});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isCodeSent = false;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialEmail != null && widget.initialEmail!.isNotEmpty) {
      _emailController.text = widget.initialEmail!;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSendCode() async {
    final email = _emailController.text.trim();
    final locale = context.read<LocaleProvider>();
    final isArabic = locale.locale.languageCode == 'ar';

    if (email.isEmpty || !email.contains('@')) {
      SoundService().playTap();
      AppFeedback.showError(
        context,
        isArabic ? 'يرجى إدخال بريد إلكتروني صالح' : 'Please enter a valid email address',
      );
      return;
    }

    SoundService().playTap();
    final auth = context.read<AuthProvider>();
    final result = await auth.forgotPassword(email);

    if (!mounted) return;

    if (result != null) {
      SoundService().playCoin();
      setState(() {
        _isCodeSent = true;
      });
      AppFeedback.showSuccess(
        context,
        isArabic
            ? 'تم إرسال كود التحقق بنجاح إلى بريدك الإلكتروني'
            : 'Verification code sent to your email',
      );
    } else {
      final err = auth.errorMessage ?? auth.errorCode;
      AppFeedback.showError(context, err, fallbackMessage: 'Failed to send reset code');
    }
  }

  Future<void> _handleResetPassword() async {
    final email = _emailController.text.trim();
    final otp = _otpController.text.trim();
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;
    final locale = context.read<LocaleProvider>();
    final isArabic = locale.locale.languageCode == 'ar';

    if (otp.isEmpty || otp.length < 4) {
      SoundService().playTap();
      AppFeedback.showError(
        context,
        isArabic ? 'يرجى إدخال رمز التحقق المكون من 6 أرقام' : 'Please enter the 6-digit verification code',
      );
      return;
    }

    if (newPassword.length < 6) {
      SoundService().playTap();
      AppFeedback.showError(
        context,
        isArabic
            ? 'يجب ألا تقل كلمة المرور عن 6 أحرف'
            : 'Password must be at least 6 characters',
      );
      return;
    }

    if (newPassword != confirmPassword) {
      SoundService().playTap();
      AppFeedback.showError(
        context,
        locale.translate('Passwords do not match'),
      );
      return;
    }

    SoundService().playTap();
    final auth = context.read<AuthProvider>();
    final success = await auth.resetPassword(
      email: email,
      otp: otp,
      newPassword: newPassword,
    );

    if (!mounted) return;

    if (success) {
      SoundService().playWin();
      AppFeedback.showSuccess(
        context,
        locale.translate('Password reset successfully'),
      );
      Navigator.pop(context);
    } else {
      final err = auth.errorMessage ?? auth.errorCode;
      AppFeedback.showError(context, err, fallbackMessage: 'Failed to reset password');
    }
  }

  Widget _buildStepIndicator(bool isArabic) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCharcoal,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildStepNode(
            stepNumber: 1,
            label: isArabic ? 'البريد' : 'Email',
            isActive: !_isCodeSent,
            isCompleted: _isCodeSent,
          ),
          Container(
            width: 24,
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: _isCodeSent ? AppTheme.primaryGreen : Colors.white24,
          ),
          _buildStepNode(
            stepNumber: 2,
            label: isArabic ? 'التحقق وكلمة المرور' : 'Verify & Reset',
            isActive: _isCodeSent,
            isCompleted: false,
          ),
        ],
      ),
    );
  }

  Widget _buildStepNode({
    required int stepNumber,
    required String label,
    required bool isActive,
    required bool isCompleted,
  }) {
    final color = isCompleted || isActive ? AppTheme.primaryGreen : AppTheme.textMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCompleted
                ? AppTheme.primaryGreen
                : (isActive ? AppTheme.primaryGreen.withValues(alpha: 0.2) : Colors.transparent),
            border: Border.all(
              color: color,
              width: 1.5,
            ),
          ),
          child: Center(
            child: isCompleted
                ? const Icon(Icons.check, size: 12, color: AppTheme.backgroundBlack)
                : Text(
                    '$stepNumber',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isActive ? AppTheme.primaryGreen : AppTheme.textMuted,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: isActive || isCompleted ? FontWeight.bold : FontWeight.w500,
            color: isActive ? AppTheme.textWhite : AppTheme.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildInputField({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    bool isPassword = false,
    bool obscure = false,
    VoidCallback? onToggleObscure,
    TextInputType keyboardType = TextInputType.text,
    TextAlign textAlign = TextAlign.start,
    TextStyle? textStyle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.textMuted,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: isPassword && obscure,
          keyboardType: keyboardType,
          textAlign: textAlign,
          style: textStyle ??
              GoogleFonts.inter(
                color: AppTheme.textWhite,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.inter(color: AppTheme.textMuted.withValues(alpha: 0.45)),
            filled: true,
            fillColor: AppTheme.surfaceCharcoal,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.white10),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.white10),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppTheme.primaryGreen, width: 1.5),
            ),
            prefixIcon: Icon(icon, color: AppTheme.textMuted, size: 22),
            suffixIcon: isPassword
                ? IconButton(
                    icon: Icon(
                      obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      color: AppTheme.textMuted,
                      size: 20,
                    ),
                    onPressed: onToggleObscure,
                  )
                : null,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final isArabic = locale.locale.languageCode == 'ar';
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundBlack,
      body: Stack(
        children: [
          // Background stadium ambient radial glow
          Positioned(
            top: -60,
            left: 0,
            right: 0,
            height: 320,
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.topCenter,
                  radius: 0.9,
                  colors: [
                    AppTheme.primaryGreen.withValues(alpha: 0.18),
                    AppTheme.backgroundBlack,
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Navigation Bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Back Button Capsule
                      InkWell(
                        onTap: () {
                          SoundService().playTap();
                          Navigator.pop(context);
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceCharcoal,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white10),
                          ),
                          child: Icon(
                            isArabic ? Icons.arrow_forward_ios : Icons.arrow_back_ios_new,
                            color: AppTheme.textWhite,
                            size: 18,
                          ),
                        ),
                      ),

                      // Language Switcher Capsule
                      InkWell(
                        onTap: () {
                          SoundService().playTap();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LanguageSelectionScreen(isFromSettings: true),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceCharcoal,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppTheme.primaryGreen.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isArabic ? '🇸🇦' : '🇬🇧',
                                style: const TextStyle(fontSize: 16),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isArabic ? 'العربية' : 'English',
                                style: GoogleFonts.inter(
                                  color: AppTheme.primaryGreen,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.arrow_drop_down, color: AppTheme.primaryGreen, size: 16),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Hero App Logo
                  Center(
                    child: AppLogo.hero(size: 92),
                  ).animate().fadeIn(duration: 400.ms).scale(),

                  const SizedBox(height: 18),

                  // Steps Indicator
                  Center(
                    child: _buildStepIndicator(isArabic),
                  ).animate().fadeIn(delay: 100.ms),

                  const SizedBox(height: 22),

                  // Header Titles
                  Center(
                    child: Text(
                      _isCodeSent
                          ? locale.translate('Reset your password')
                          : locale.translate('FORGOT PASSWORD'),
                      style: GoogleFonts.oswald(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textWhite,
                        letterSpacing: 1,
                      ),
                    ),
                  ).animate().fadeIn(delay: 150.ms),

                  const SizedBox(height: 8),

                  Center(
                    child: Text(
                      _isCodeSent
                          ? (isArabic
                              ? 'تحقق من صندوق الوارد في بريدك الإلكتروني وأدخل كود التحقق'
                              : 'Check your email inbox and enter the 6-digit verification code')
                          : locale.translate('Enter your registered email to receive a verification code'),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        color: AppTheme.textMuted,
                        height: 1.4,
                      ),
                    ),
                  ).animate().fadeIn(delay: 200.ms),

                  const SizedBox(height: 28),

                  // Animated Switcher between Step 1 and Step 2
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    child: !_isCodeSent
                        ? _buildStepOneContent(context, auth, locale, isArabic)
                        : _buildStepTwoContent(context, auth, locale, isArabic),
                  ),

                  const SizedBox(height: 24),

                  // Return to Login Link
                  Center(
                    child: TextButton.icon(
                      onPressed: () {
                        SoundService().playTap();
                        Navigator.pop(context);
                      },
                      icon: Icon(
                        isArabic ? Icons.arrow_forward : Icons.arrow_back,
                        size: 16,
                        color: AppTheme.textMuted,
                      ),
                      label: Text(
                        isArabic ? 'العودة لتسجيل الدخول' : 'Back to Login',
                        style: GoogleFonts.inter(
                          color: AppTheme.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepOneContent(
    BuildContext context,
    AuthProvider auth,
    LocaleProvider locale,
    bool isArabic,
  ) {
    return Column(
      key: const ValueKey('step_one'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Email Input Field
        _buildInputField(
          label: locale.translate('Email'),
          hint: locale.translate('Enter your email'),
          icon: Icons.email_outlined,
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
        ).animate().fadeIn(duration: 300.ms),

        const SizedBox(height: 24),

        // Send Code Button with Emerald Glow
        ElevatedButton(
          onPressed: auth.isLoading ? null : _handleSendCode,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryGreen,
            foregroundColor: AppTheme.backgroundBlack,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            padding: const EdgeInsets.symmetric(vertical: 16),
            elevation: 6,
            shadowColor: AppTheme.primaryGreen.withValues(alpha: 0.35),
          ),
          child: auth.isLoading
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(color: AppTheme.backgroundBlack, strokeWidth: 2.5),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.send_rounded, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      locale.translate('SEND CODE'),
                      style: GoogleFonts.oswald(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
        ).animate().fadeIn(delay: 150.ms),
      ],
    );
  }

  Widget _buildStepTwoContent(
    BuildContext context,
    AuthProvider auth,
    LocaleProvider locale,
    bool isArabic,
  ) {
    return Column(
      key: const ValueKey('step_two'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Sent Email Confirmation Card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppTheme.surfaceCharcoal,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.primaryGreen.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.mark_email_read_rounded, color: AppTheme.primaryGreen, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic ? 'تم الإرسال إلى:' : 'Code sent to:',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      _emailController.text.trim(),
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        color: AppTheme.textWhite,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, color: AppTheme.primaryGreen, size: 18),
                tooltip: isArabic ? 'تغيير البريد' : 'Change email',
                onPressed: () {
                  SoundService().playTap();
                  setState(() => _isCodeSent = false);
                },
              ),
            ],
          ),
        ).animate().fadeIn(duration: 300.ms),

        const SizedBox(height: 20),

        // OTP Verification Code Field with prominent centered style
        _buildInputField(
          label: locale.translate('Verification Code'),
          hint: '• • • • • •',
          icon: Icons.pin_outlined,
          controller: _otpController,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          textStyle: GoogleFonts.oswald(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            letterSpacing: 10,
            color: AppTheme.primaryGreen,
          ),
        ).animate().fadeIn(delay: 100.ms),

        const SizedBox(height: 18),

        // New Password Field
        _buildInputField(
          label: locale.translate('New Password'),
          hint: locale.translate('Enter new password'),
          icon: Icons.lock_outline,
          controller: _newPasswordController,
          isPassword: true,
          obscure: _obscureNewPassword,
          onToggleObscure: () {
            setState(() => _obscureNewPassword = !_obscureNewPassword);
          },
        ).animate().fadeIn(delay: 150.ms),

        const SizedBox(height: 18),

        // Confirm Password Field
        _buildInputField(
          label: locale.translate('Confirm Password'),
          hint: locale.translate('Confirm your password'),
          icon: Icons.lock_reset_outlined,
          controller: _confirmPasswordController,
          isPassword: true,
          obscure: _obscureConfirmPassword,
          onToggleObscure: () {
            setState(() => _obscureConfirmPassword = !_obscureConfirmPassword);
          },
        ).animate().fadeIn(delay: 200.ms),

        const SizedBox(height: 26),

        // Reset Password Submit Button
        ElevatedButton(
          onPressed: auth.isLoading ? null : _handleResetPassword,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryGreen,
            foregroundColor: AppTheme.backgroundBlack,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            padding: const EdgeInsets.symmetric(vertical: 16),
            elevation: 6,
            shadowColor: AppTheme.primaryGreen.withValues(alpha: 0.35),
          ),
          child: auth.isLoading
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(color: AppTheme.backgroundBlack, strokeWidth: 2.5),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check_circle_outline, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      locale.translate('RESET PASSWORD'),
                      style: GoogleFonts.oswald(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
        ).animate().fadeIn(delay: 250.ms),

        const SizedBox(height: 14),

        // Resend Code Option
        Center(
          child: TextButton.icon(
            onPressed: auth.isLoading ? null : _handleSendCode,
            icon: const Icon(Icons.refresh, size: 16, color: AppTheme.textMuted),
            label: Text(
              isArabic ? 'لم تستلم الكود؟ أعد الإرسال' : 'Didn\'t get the code? Resend',
              style: GoogleFonts.inter(
                color: AppTheme.textMuted,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
