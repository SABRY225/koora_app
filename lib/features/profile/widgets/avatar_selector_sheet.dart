import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../core/providers/app_state_provider.dart';
import '../../../core/providers/locale_provider.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_feedback.dart';

class AvatarHelper {
  static const List<String> avatarAssets = [
    'assets/avatars/avatar_1.png',
    'assets/avatars/avatar_2.png',
    'assets/avatars/avatar_3.png',
    'assets/avatars/avatar_4.png',
    'assets/avatars/avatar_5.png',
    'assets/avatars/avatar_6.png',
    'assets/avatars/avatar_7.png',
    'assets/avatars/avatar_8.png',
    'assets/avatars/avatar_9.png',
    'assets/avatars/avatar_10.png',
    'assets/avatars/avatar_11.png',
    'assets/avatars/avatar_12.png',
  ];

  static const List<String> avatarNames = [
    'El Matador',
    'La Pulga',
    'The Captain',
    'Robo Striker',
    'Playmaker 10',
    'The Wall',
    'Iron Keeper',
    'Speedy Winger',
    'The Boss',
    'Golden Legend',
    'Wonderkid',
    'Mastermind',
  ];
}

class UserAvatarView extends StatelessWidget {
  final String? avatarUrl;
  final String username;
  final double radius;
  final bool showGlow;
  final bool showEditBadge;
  final VoidCallback? onEdit;

  const UserAvatarView({
    super.key,
    this.avatarUrl,
    required this.username,
    this.radius = 48,
    this.showGlow = true,
    this.showEditBadge = false,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    Widget avatarContent;

    final url = avatarUrl?.trim() ?? '';
    if (url.startsWith('assets/')) {
      avatarContent = Image.asset(
        url,
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallbackLetter(),
      );
    } else if (url.startsWith('http')) {
      avatarContent = Image.network(
        url,
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallbackLetter(),
      );
    } else {
      avatarContent = _fallbackLetter();
    }

    final avatarCircle = Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppTheme.surfaceCharcoal,
        border: Border.all(color: AppTheme.primaryGreen, width: 2.5),
        boxShadow: showGlow
            ? [
                BoxShadow(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.35),
                  blurRadius: 18,
                  spreadRadius: 2,
                )
              ]
            : null,
      ),
      child: ClipOval(child: avatarContent),
    );

    if (!showEditBadge) return avatarCircle;

    return GestureDetector(
      onTap: onEdit,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatarCircle,
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen,
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.backgroundBlack, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: const Icon(Icons.edit, size: 14, color: AppTheme.backgroundBlack),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackLetter() {
    return Container(
      color: AppTheme.surfaceCharcoal,
      alignment: Alignment.center,
      child: Text(
        username.isNotEmpty ? username.substring(0, 1).toUpperCase() : 'U',
        style: GoogleFonts.oswald(
          fontSize: radius * 0.9,
          color: AppTheme.primaryGreen,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class AvatarSelectorSheet extends StatelessWidget {
  const AvatarSelectorSheet({super.key});

  static void show(BuildContext context) {
    SoundService().playTap();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const AvatarSelectorSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final locale = context.watch<LocaleProvider>();
    final isArabic = locale.locale.languageCode == 'ar';
    final currentAvatar = appState.currentUser?.avatarUrl ?? '';

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceCharcoal,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.sports_soccer_rounded, color: AppTheme.primaryGreen, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    isArabic ? 'اختر شخصيتك الكروية' : 'CHOOSE YOUR AVATAR',
                    style: GoogleFonts.oswald(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textWhite,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, color: AppTheme.textMuted, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),

          Text(
            isArabic
                ? 'حدد مظهرك الكروي الفريد الذي سيظهر للمنافسين في المباريات'
                : 'Select your signature look to display on match leaderboards',
            style: GoogleFonts.inter(fontSize: 11.5, color: AppTheme.textMuted),
          ),

          const SizedBox(height: 18),

          // Avatars Grid
          Expanded(
            child: GridView.builder(
              itemCount: AvatarHelper.avatarAssets.length,
              physics: const BouncingScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 0.88,
              ),
              itemBuilder: (context, index) {
                final asset = AvatarHelper.avatarAssets[index];
                final name = AvatarHelper.avatarNames[index];
                final isSelected = currentAvatar == asset;

                return GestureDetector(
                  onTap: () async {
                    SoundService().playCoin();
                    final success = await context.read<AppStateProvider>().updateUserAvatar(asset);
                    if (context.mounted) {
                      Navigator.pop(context);
                      if (success) {
                        AppFeedback.showSuccess(
                          context,
                          locale.translate('Profile updated successfully'),
                        );
                      } else {
                        AppFeedback.showError(
                          context,
                          locale.translate('Failed to update avatar'),
                        );
                      }
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.primaryGreen.withValues(alpha: 0.12)
                          : AppTheme.backgroundBlack.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected ? AppTheme.goldAccent : Colors.white10,
                        width: isSelected ? 2 : 1,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: AppTheme.goldAccent.withValues(alpha: 0.3),
                                blurRadius: 10,
                                spreadRadius: 1,
                              )
                            ]
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          alignment: Alignment.bottomRight,
                          children: [
                            Container(
                              width: 62,
                              height: 62,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected ? AppTheme.goldAccent : Colors.white24,
                                  width: 2,
                                ),
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  asset,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            if (isSelected)
                              Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: AppTheme.goldAccent,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  size: 14,
                                  color: AppTheme.backgroundBlack,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          name,
                          style: GoogleFonts.oswald(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            color: isSelected ? AppTheme.goldAccent : AppTheme.textWhite,
                            letterSpacing: 0.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
