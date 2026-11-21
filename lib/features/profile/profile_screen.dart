import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/app_state_provider.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/locale_provider.dart';
import '../../core/providers/wallet_provider.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/app_feedback.dart';
import '../../core/widgets/app_logo.dart';
import '../auth/login_screen.dart';
import '../language/language_selection_screen.dart';
import '../ranking/ranking_screen.dart';
import '../wallet/wallet_screen.dart';
import 'widgets/avatar_selector_sheet.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshProfileData();
    });
  }

  Future<void> _refreshProfileData() async {
    await Future.wait([
      context.read<AppStateProvider>().fetchUserProfile(),
      context.read<WalletProvider>().fetchTransactions(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final locale = context.watch<LocaleProvider>();
    final isArabic = locale.locale.languageCode == 'ar';
    final user = appState.currentUser ??
        User(
          id: '',
          username: 'Player',
          avatarUrl: 'assets/avatars/avatar_1.png',
          coins: 500,
          globalRank: 1,
          rankingPoints: 1000,
          totalGames: 0,
          wins: 0,
          totalCoinsEarned: 500,
        );
    final sound = SoundService();

    if (appState.isLoading && appState.currentUser == null) {
      return const Scaffold(
        backgroundColor: AppTheme.backgroundBlack,
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.primaryGreen),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundBlack,
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64.0),
        child: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: AppBar(
              backgroundColor: AppTheme.backgroundBlack.withValues(alpha: 0.75),
              elevation: 0,
              automaticallyImplyLeading: false,
              titleSpacing: 20,
              title: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppTheme.primaryGreen,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryGreen,
                          blurRadius: 6,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    locale.translate('PROFILE'),
                    style: GoogleFonts.oswald(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      color: AppTheme.textWhite,
                    ),
                  ),
                ],
              ),
              actions: [
                // Sound Toggle
                IconButton(
                  tooltip: isArabic ? 'الصوت' : 'Sound FX',
                  icon: Icon(
                    sound.isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                    color: sound.isMuted ? AppTheme.textMuted : AppTheme.primaryGreen,
                    size: 22,
                  ),
                  onPressed: () {
                    sound.playTap();
                    sound.toggleMute();
                    setState(() {});
                  },
                ),
                // Language Switcher
                IconButton(
                  tooltip: isArabic ? 'تغيير اللغة' : 'Change Language',
                  icon: const Icon(Icons.language_rounded, color: AppTheme.textWhite, size: 22),
                  onPressed: () {
                    sound.playTap();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LanguageSelectionScreen(isFromSettings: true),
                      ),
                    );
                  },
                ),
                // Logout with confirmation
                IconButton(
                  tooltip: isArabic ? 'تسجيل الخروج' : 'Log Out',
                  icon: const Icon(Icons.logout_rounded, color: AppTheme.errorRed, size: 22),
                  onPressed: () => _confirmLogout(context, locale, isArabic),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        color: AppTheme.primaryGreen,
        backgroundColor: AppTheme.surfaceCharcoal,
        onRefresh: _refreshProfileData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 76,
            bottom: 110,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. ELITE PLAYER IDENTITY HERO CARD
              _buildPlayerHeroCard(context, user, isArabic, locale)
                  .animate()
                  .fadeIn(duration: 400.ms)
                  .slideY(begin: 0.1, end: 0),

              const SizedBox(height: 18),

              // 2. SPORTS STATS HUD (4 TILES + PROGRESS)
              _buildStatsHUD(context, user, isArabic, locale)
                  .animate()
                  .fadeIn(delay: 150.ms, duration: 400.ms),

              const SizedBox(height: 18),

              // 3. FINANCIAL WALLET CARD (BALANCE + SHORTCUT)
              _buildWalletCard(context, user, isArabic, locale)
                  .animate()
                  .fadeIn(delay: 250.ms, duration: 400.ms),

              const SizedBox(height: 22),

              // 4. TROPHY CABINET & ACHIEVEMENTS
              _buildAchievementsSection(user, isArabic, locale)
                  .animate()
                  .fadeIn(delay: 350.ms, duration: 400.ms),

              const SizedBox(height: 22),

              // 5. ACCOUNT & SECURITY SETTINGS
              _buildAccountSettingsSection(context, user, isArabic, locale)
                  .animate()
                  .fadeIn(delay: 450.ms, duration: 400.ms),

              const SizedBox(height: 36),

              // 6. BRAND FOOTER
              _buildBrandFooter(isArabic)
                  .animate()
                  .fadeIn(delay: 550.ms, duration: 400.ms),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. ELITE PLAYER IDENTITY HERO CARD
  // ---------------------------------------------------------------------------
  Widget _buildPlayerHeroCard(
    BuildContext context,
    User user,
    bool isArabic,
    LocaleProvider locale,
  ) {
    final sound = SoundService();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1F242B),
            AppTheme.surfaceCharcoal,
            const Color(0xFF14171A),
          ],
        ),
        border: Border.all(
          color: AppTheme.primaryGreen.withValues(alpha: 0.25),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: AppTheme.primaryGreen.withValues(alpha: 0.08),
            blurRadius: 28,
            spreadRadius: -4,
          ),
        ],
      ),
      child: Stack(
        children: [
          // Background stadium ambient light
          Positioned(
            top: -40,
            right: isArabic ? null : -40,
            left: isArabic ? -40 : null,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppTheme.primaryGreen.withValues(alpha: 0.2),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Top Tier Ribbon & Global Rank Pill
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Tier Tag
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryGreen.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppTheme.primaryGreen.withValues(alpha: 0.4),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.verified, color: AppTheme.primaryGreen, size: 14),
                          const SizedBox(width: 5),
                          Text(
                            user.wins >= 5 ? 'PRO PREDICTOR' : 'LEAGUE ROOKIE',
                            style: GoogleFonts.oswald(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.8,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Global Rank Pill (Interactive)
                    InkWell(
                      onTap: () {
                        sound.playTap();
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const RankingScreen()),
                        );
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppTheme.goldAccent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppTheme.goldAccent.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.emoji_events, color: AppTheme.goldAccent, size: 15),
                            const SizedBox(width: 6),
                            Text(
                              '#${user.globalRank > 0 ? user.globalRank : 1}',
                              style: GoogleFonts.oswald(
                                color: AppTheme.goldAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'GLOBAL',
                              style: GoogleFonts.inter(
                                color: AppTheme.goldAccent.withValues(alpha: 0.8),
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.arrow_forward_ios_rounded, color: AppTheme.goldAccent, size: 10),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // Player Avatar with glowing ring & edit badge
                Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Radial glow behind avatar
                      Container(
                        width: 114,
                        height: 114,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primaryGreen.withValues(alpha: 0.35),
                              blurRadius: 22,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                      UserAvatarView(
                        avatarUrl: user.avatarUrl,
                        username: user.username,
                        radius: 50,
                        showGlow: true,
                        showEditBadge: true,
                        onEdit: () => AvatarSelectorSheet.show(context),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Username with quick-edit pen
                InkWell(
                  onTap: () => _showEditUsernameDialog(context, user.username),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          user.username,
                          style: GoogleFonts.oswald(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                            color: AppTheme.textWhite,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryGreen.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.edit_rounded,
                            color: AppTheme.primaryGreen,
                            size: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Tagline / ID
                Text(
                  isArabic ? 'انقر على الصورة أو الاسم لتعديل بياناتك' : 'Tap avatar or name to customize',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. SPORTS STATS HUD (4 TILES + WIN RATIO GAUGE)
  // ---------------------------------------------------------------------------
  Widget _buildStatsHUD(
    BuildContext context,
    User user,
    bool isArabic,
    LocaleProvider locale,
  ) {
    final sound = SoundService();
    final winRatio = user.totalGames > 0 ? (user.wins / user.totalGames) : 0.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.analytics_outlined, color: AppTheme.primaryGreen, size: 18),
                const SizedBox(width: 8),
                Text(
                  isArabic ? 'إحصائيات الأداء الكروي' : 'PERFORMANCE HUD',
                  style: GoogleFonts.oswald(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                    color: AppTheme.textWhite,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // 4-Card Grid
          Row(
            children: [
              // Total Matches
              Expanded(
                child: _buildHUDCard(
                  icon: Icons.sports_soccer,
                  label: locale.translate('GAMES'),
                  value: '${user.totalGames}',
                  iconColor: Colors.blueAccent,
                ),
              ),
              const SizedBox(width: 8),
              // Wins
              Expanded(
                child: _buildHUDCard(
                  icon: Icons.emoji_events_rounded,
                  label: locale.translate('WINS'),
                  value: '${user.wins}',
                  iconColor: AppTheme.goldAccent,
                  isHighlighted: true,
                ),
              ),
              const SizedBox(width: 8),
              // Win Rate
              Expanded(
                child: _buildHUDCard(
                  icon: Icons.pie_chart_outline_rounded,
                  label: isArabic ? 'الفوز' : 'WIN %',
                  value: '${user.winRate}%',
                  iconColor: AppTheme.primaryGreen,
                  textColor: AppTheme.primaryGreen,
                ),
              ),
              const SizedBox(width: 8),
              // Ranking Points (RP)
              Expanded(
                child: _buildHUDCard(
                  icon: Icons.military_tech_rounded,
                  label: 'RP',
                  value: '${user.rankingPoints}',
                  iconColor: AppTheme.goldAccent,
                  onTap: () {
                    sound.playTap();
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const RankingScreen()),
                    );
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Win Rate Progress Gauge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.surfaceCharcoal,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isArabic ? 'نسبة الانتصارات في المباريات' : 'Match Victory Ratio',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textMuted,
                      ),
                    ),
                    Text(
                      '${user.wins} / ${user.totalGames} ${isArabic ? 'فوز' : 'W'}',
                      style: GoogleFonts.oswald(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textWhite,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: winRatio.clamp(0.0, 1.0),
                    minHeight: 7,
                    backgroundColor: AppTheme.backgroundBlack,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryGreen),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHUDCard({
    required IconData icon,
    required String label,
    required String value,
    required Color iconColor,
    Color? textColor,
    bool isHighlighted = false,
    VoidCallback? onTap,
  }) {
    final widget = Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCharcoal,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isHighlighted
              ? AppTheme.goldAccent.withValues(alpha: 0.4)
              : (onTap != null ? AppTheme.primaryGreen.withValues(alpha: 0.3) : Colors.white10),
          width: 1.2,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.oswald(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: textColor ?? AppTheme.textWhite,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: AppTheme.textMuted,
              letterSpacing: 0.5,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: widget,
      );
    }
    return widget;
  }

  // ---------------------------------------------------------------------------
  // 3. FINANCIAL WALLET CARD (BALANCE & SHORTCUT)
  // ---------------------------------------------------------------------------
  Widget _buildWalletCard(
    BuildContext context,
    User user,
    bool isArabic,
    LocaleProvider locale,
  ) {
    final sound = SoundService();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF262217),
            AppTheme.surfaceCharcoal,
          ],
        ),
        border: Border.all(
          color: AppTheme.goldAccent.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Balance info
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.goldAccent.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.monetization_on, color: AppTheme.goldAccent, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        locale.translate('BALANCE'),
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      Text(
                        '${user.coins}',
                        style: GoogleFonts.oswald(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.goldAccent,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Open Wallet button
              ElevatedButton.icon(
                onPressed: () {
                  sound.playTap();
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const WalletScreen()),
                  );
                },
                icon: const Icon(Icons.account_balance_wallet_outlined, size: 16),
                label: Text(
                  isArabic ? 'المحفظة' : 'WALLET',
                  style: GoogleFonts.oswald(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.goldAccent,
                  foregroundColor: AppTheme.backgroundBlack,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(color: Colors.white12, height: 1),
          const SizedBox(height: 12),

          // Total coins earned stat
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.military_tech_outlined, color: AppTheme.primaryGreen, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    locale.translate('Total Coins Earned'),
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
              Text(
                '${user.totalCoinsEarned}',
                style: GoogleFonts.oswald(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textWhite,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. TROPHY CABINET & ACHIEVEMENTS SECTION
  // ---------------------------------------------------------------------------
  Widget _buildAchievementsSection(User user, bool isArabic, LocaleProvider locale) {
    final achievements = [
      {
        'title': isArabic ? 'أول انتصار' : 'First Blood',
        'desc': isArabic ? 'الفوز في أول مباراة' : 'Win 1 match',
        'icon': Icons.emoji_events,
        'unlocked': user.wins >= 1,
        'color': AppTheme.goldAccent,
      },
      {
        'title': isArabic ? 'محارب مخضرم' : 'Veteran',
        'desc': isArabic ? 'خوض 5 مباريات' : 'Play 5 matches',
        'icon': Icons.shield_rounded,
        'unlocked': user.totalGames >= 5,
        'color': Colors.blueAccent,
      },
      {
        'title': isArabic ? 'جامع العملات' : 'Coin Tycoon',
        'desc': isArabic ? 'جمع 2000 كوينز' : 'Earn 2,000 coins',
        'icon': Icons.monetization_on,
        'unlocked': user.totalCoinsEarned >= 2000,
        'color': AppTheme.primaryGreen,
      },
      {
        'title': isArabic ? 'نجم الترتيب' : 'Rank Master',
        'desc': isArabic ? 'تجاوز 1200 نقطة RP' : 'Reach 1,200 RP',
        'icon': Icons.star_rounded,
        'unlocked': user.rankingPoints >= 1200,
        'color': Colors.purpleAccent,
      },
    ];

    final unlockedCount = achievements.where((a) => a['unlocked'] as bool).length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section header with unlocked pill
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.military_tech_rounded, color: AppTheme.goldAccent, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    isArabic ? 'خزانة الكؤوس والإنجازات' : 'TROPHY CABINET',
                    style: GoogleFonts.oswald(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.1,
                      color: AppTheme.textWhite,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.goldAccent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.goldAccent.withValues(alpha: 0.4)),
                ),
                child: Text(
                  '$unlockedCount / ${achievements.length} ${isArabic ? 'مفتوح' : 'UNLOCKED'}',
                  style: GoogleFonts.oswald(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.goldAccent,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // 2x2 Achievement Badges
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: achievements.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.3,
            ),
            itemBuilder: (context, index) {
              final a = achievements[index];
              final unlocked = a['unlocked'] as bool;
              final color = a['color'] as Color;

              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceCharcoal,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: unlocked ? color.withValues(alpha: 0.6) : Colors.white10,
                    width: unlocked ? 1.5 : 1,
                  ),
                  boxShadow: unlocked
                      ? [
                          BoxShadow(
                            color: color.withValues(alpha: 0.15),
                            blurRadius: 8,
                          )
                        ]
                      : null,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: unlocked ? color.withValues(alpha: 0.15) : Colors.white10,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        unlocked ? (a['icon'] as IconData) : Icons.lock_outline_rounded,
                        size: 20,
                        color: unlocked ? color : Colors.white38,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            a['title'] as String,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: unlocked ? AppTheme.textWhite : Colors.white38,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            a['desc'] as String,
                            style: GoogleFonts.inter(
                              fontSize: 9.5,
                              color: unlocked ? AppTheme.textMuted : Colors.white24,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 5. ACCOUNT & SECURITY SETTINGS
  // ---------------------------------------------------------------------------
  Widget _buildAccountSettingsSection(
    BuildContext context,
    User user,
    bool isArabic,
    LocaleProvider locale,
  ) {
    final sound = SoundService();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.security_rounded, color: AppTheme.primaryGreen, size: 18),
                const SizedBox(width: 8),
                Text(
                  locale.translate('Account & Security'),
                  style: GoogleFonts.oswald(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                    color: AppTheme.textWhite,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          Container(
            decoration: BoxDecoration(
              color: AppTheme.surfaceCharcoal,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                // 1. Edit Username
                _buildSettingsTile(
                  icon: Icons.person_outline_rounded,
                  iconColor: AppTheme.primaryGreen,
                  title: locale.translate('Edit Username'),
                  subtitle: '@${user.username}',
                  subtitleColor: AppTheme.primaryGreen,
                  trailing: const Icon(Icons.edit_outlined, color: AppTheme.textMuted, size: 18),
                  onTap: () => _showEditUsernameDialog(context, user.username),
                ),

                const Divider(color: Colors.white10, height: 1, indent: 16, endIndent: 16),

                // 2. Change Password
                _buildSettingsTile(
                  icon: Icons.lock_reset_rounded,
                  iconColor: AppTheme.goldAccent,
                  title: locale.translate('Change Password'),
                  subtitle: isArabic ? 'تحديث كلمة المرور الخاصة بحسابك' : 'Update your account password',
                  trailing: Icon(
                    isArabic ? Icons.arrow_back_ios_new : Icons.arrow_forward_ios,
                    color: AppTheme.textMuted,
                    size: 14,
                  ),
                  onTap: () => _showChangePasswordSheet(context),
                ),

                const Divider(color: Colors.white10, height: 1, indent: 16, endIndent: 16),

                // 3. Language Selection
                _buildSettingsTile(
                  icon: Icons.language_rounded,
                  iconColor: Colors.blueAccent,
                  title: locale.translate('Language'),
                  subtitle: isArabic ? 'العربية' : 'English',
                  trailing: Icon(
                    isArabic ? Icons.arrow_back_ios_new : Icons.arrow_forward_ios,
                    color: AppTheme.textMuted,
                    size: 14,
                  ),
                  onTap: () {
                    sound.playTap();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LanguageSelectionScreen(isFromSettings: true),
                      ),
                    );
                  },
                ),

                const Divider(color: Colors.white10, height: 1, indent: 16, endIndent: 16),

                // 4. Delete Account
                _buildSettingsTile(
                  icon: Icons.delete_forever_rounded,
                  iconColor: AppTheme.errorRed,
                  title: locale.translate('Delete Account'),
                  titleColor: AppTheme.errorRed,
                  subtitle: isArabic ? 'حذف حسابك وبياناتك نهائياً' : 'Permanently remove your account',
                  subtitleColor: AppTheme.errorRed.withValues(alpha: 0.7),
                  trailing: Icon(
                    isArabic ? Icons.arrow_back_ios_new : Icons.arrow_forward_ios,
                    color: AppTheme.errorRed.withValues(alpha: 0.7),
                    size: 14,
                  ),
                  onTap: () => _showDeleteAccountDialog(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    Color? titleColor,
    required String subtitle,
    Color? subtitleColor,
    required Widget trailing,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(
        title,
        style: GoogleFonts.inter(
          fontWeight: FontWeight.bold,
          color: titleColor ?? AppTheme.textWhite,
          fontSize: 14.5,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.inter(
          color: subtitleColor ?? AppTheme.textMuted,
          fontSize: 11.5,
          fontWeight: subtitleColor != null ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }

  // ---------------------------------------------------------------------------
  // 6. BRAND FOOTER
  // ---------------------------------------------------------------------------
  Widget _buildBrandFooter(bool isArabic) {
    return Center(
      child: Column(
        children: [
          AppLogo.compact(size: 40, borderRadius: 10),
          const SizedBox(height: 8),
          Text(
            'FUTBALLA',
            style: GoogleFonts.oswald(
              fontSize: 16,
              letterSpacing: 2.5,
              fontWeight: FontWeight.bold,
              color: AppTheme.textMuted,
            ),
          ),
          Text(
            isArabic ? 'الإصدار 1.0.0 • عش تجربة كرة القدم الاحترافية' : 'Version 1.0.0 • Ultimate Fantasy League',
            style: GoogleFonts.inter(
              fontSize: 11,
              color: Colors.white24,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DIALOGS & BOTTOM SHEETS
  // ---------------------------------------------------------------------------

  void _confirmLogout(BuildContext context, LocaleProvider locale, bool isArabic) {
    SoundService().playTap();
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppTheme.surfaceCharcoal,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              const Icon(Icons.logout_rounded, color: AppTheme.errorRed, size: 24),
              const SizedBox(width: 10),
              Text(
                isArabic ? 'تسجيل الخروج' : 'Log Out',
                style: GoogleFonts.oswald(
                  color: AppTheme.textWhite,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            ],
          ),
          content: Text(
            isArabic
                ? 'هل أنت متأكد من رغبتك في تسجيل الخروج من التطبيق؟'
                : 'Are you sure you want to log out of your account?',
            style: GoogleFonts.inter(color: AppTheme.textMuted, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(locale.translate('CANCEL'), style: const TextStyle(color: AppTheme.textMuted)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                SoundService().playTap();
                await context.read<AuthProvider>().logout();
                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorRed,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(
                isArabic ? 'خروج' : 'LOG OUT',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showEditUsernameDialog(BuildContext context, String currentUsername) {
    SoundService().playTap();
    final controller = TextEditingController(text: currentUsername);
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final locale = ctx.watch<LocaleProvider>();
            final isArabic = locale.locale.languageCode == 'ar';

            return AlertDialog(
              backgroundColor: AppTheme.surfaceCharcoal,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              title: Row(
                children: [
                  const Icon(Icons.person_outline, color: AppTheme.primaryGreen, size: 24),
                  const SizedBox(width: 10),
                  Text(
                    locale.translate('Edit Username'),
                    style: GoogleFonts.oswald(
                      color: AppTheme.textWhite,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isArabic
                        ? 'أدخل اسم المستخدم الجديد (3 إلى 50 حرفاً/أرقام):'
                        : 'Enter your new unique username (3-50 chars):',
                    style: GoogleFonts.inter(color: AppTheme.textMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    style: GoogleFonts.inter(color: AppTheme.textWhite, fontWeight: FontWeight.bold),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppTheme.backgroundBlack,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.white12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.white12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppTheme.primaryGreen),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: Text(locale.translate('CANCEL'), style: const TextStyle(color: AppTheme.textMuted)),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final newUsername = controller.text.trim();
                          if (newUsername.length < 3) {
                            AppFeedback.showError(
                              context,
                              isArabic
                                  ? 'يجب أن يكون اسم المستخدم 3 أحرف على الأقل'
                                  : 'Username must be at least 3 characters',
                            );
                            return;
                          }
                          if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(newUsername)) {
                            AppFeedback.showError(
                              context,
                              isArabic
                                  ? 'اسم المستخدم يمكن أن يحتوي على أحرف وأرقام و _ فقط'
                                  : 'Username can only contain letters, numbers, and underscores',
                            );
                            return;
                          }

                          setDialogState(() => isSaving = true);
                          final appState = context.read<AppStateProvider>();
                          final ok = await appState.updateProfile(username: newUsername);

                          if (!context.mounted) return;
                          setDialogState(() => isSaving = false);

                          if (ok) {
                            Navigator.pop(ctx);
                            SoundService().playCoin();
                            AppFeedback.showSuccess(
                              context,
                              locale.translate('Profile updated successfully'),
                            );
                          } else {
                            final err = appState.errorMessage;
                            AppFeedback.showError(
                              context,
                              err,
                              fallbackMessage: 'Failed to update username',
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: AppTheme.backgroundBlack,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: isSaving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(color: AppTheme.backgroundBlack, strokeWidth: 2),
                        )
                      : Text(
                          locale.translate('SAVE CHANGES'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showChangePasswordSheet(BuildContext context) {
    SoundService().playTap();
    final currentPassController = TextEditingController();
    final newPassController = TextEditingController();
    final confirmPassController = TextEditingController();
    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final locale = ctx.watch<LocaleProvider>();
            final isArabic = locale.locale.languageCode == 'ar';

            return Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 24,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              decoration: const BoxDecoration(
                color: AppTheme.surfaceCharcoal,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.goldAccent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.lock_reset_rounded, color: AppTheme.goldAccent, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          locale.translate('Change Password'),
                          style: GoogleFonts.oswald(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textWhite,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Current Password
                    _buildSheetTextField(
                      label: locale.translate('Current Password'),
                      hint: locale.translate('Enter current password'),
                      controller: currentPassController,
                      obscure: obscureCurrent,
                      onToggleObscure: () {
                        setSheetState(() => obscureCurrent = !obscureCurrent);
                      },
                    ),
                    const SizedBox(height: 14),

                    // New Password
                    _buildSheetTextField(
                      label: locale.translate('New Password'),
                      hint: locale.translate('Enter new password'),
                      controller: newPassController,
                      obscure: obscureNew,
                      onToggleObscure: () {
                        setSheetState(() => obscureNew = !obscureNew);
                      },
                    ),
                    const SizedBox(height: 14),

                    // Confirm New Password
                    _buildSheetTextField(
                      label: locale.translate('Confirm Password'),
                      hint: locale.translate('Confirm your password'),
                      controller: confirmPassController,
                      obscure: obscureConfirm,
                      onToggleObscure: () {
                        setSheetState(() => obscureConfirm = !obscureConfirm);
                      },
                    ),
                    const SizedBox(height: 24),

                    // Submit Button
                    ElevatedButton(
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              final cur = currentPassController.text;
                              final nw = newPassController.text;
                              final conf = confirmPassController.text;

                              if (cur.isEmpty || nw.isEmpty) {
                                AppFeedback.showError(
                                  context,
                                  isArabic ? 'يرجى ملء جميع الحقول' : 'Please fill all fields',
                                );
                                return;
                              }
                              if (nw.length < 6) {
                                AppFeedback.showError(
                                  context,
                                  isArabic
                                      ? 'يجب ألا تقل كلمة المرور الجديدة عن 6 أحرف'
                                      : 'New password must be at least 6 characters',
                                );
                                return;
                              }
                              if (nw != conf) {
                                AppFeedback.showError(
                                  context,
                                  locale.translate('Passwords do not match'),
                                );
                                return;
                              }

                              setSheetState(() => isSubmitting = true);
                              final auth = context.read<AuthProvider>();
                              final ok = await auth.changePassword(
                                currentPassword: cur,
                                newPassword: nw,
                              );

                              if (!context.mounted) return;
                              setSheetState(() => isSubmitting = false);

                              if (ok) {
                                Navigator.pop(ctx);
                                SoundService().playWin();
                                AppFeedback.showSuccess(
                                  context,
                                  locale.translate('Password changed successfully'),
                                );
                              } else {
                                final err = auth.errorMessage ?? auth.errorCode;
                                AppFeedback.showError(
                                  context,
                                  err,
                                  fallbackMessage: 'Failed to change password',
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        foregroundColor: AppTheme.backgroundBlack,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(color: AppTheme.backgroundBlack, strokeWidth: 2),
                            )
                          : Text(
                              locale.translate('UPDATE PASSWORD'),
                              style: GoogleFonts.oswald(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    SoundService().playTap();
    bool isDeleting = false;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final locale = ctx.watch<LocaleProvider>();

            return AlertDialog(
              backgroundColor: AppTheme.surfaceCharcoal,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              title: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: AppTheme.errorRed, size: 28),
                  const SizedBox(width: 10),
                  Text(
                    locale.translate('Delete Account'),
                    style: GoogleFonts.oswald(
                      color: AppTheme.errorRed,
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                    ),
                  ),
                ],
              ),
              content: Text(
                locale.translate('Delete Account Warning'),
                style: GoogleFonts.inter(
                  color: AppTheme.textMuted,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isDeleting ? null : () => Navigator.pop(ctx),
                  child: Text(locale.translate('CANCEL'), style: const TextStyle(color: AppTheme.textMuted)),
                ),
                ElevatedButton(
                  onPressed: isDeleting
                      ? null
                      : () async {
                          setDialogState(() => isDeleting = true);
                          final auth = context.read<AuthProvider>();
                          final ok = await auth.deleteAccount();

                          if (!context.mounted) return;
                          setDialogState(() => isDeleting = false);

                          if (ok) {
                            Navigator.pop(ctx);
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(builder: (_) => const LoginScreen()),
                              (route) => false,
                            );
                            AppFeedback.showSuccess(
                              context,
                              locale.translate('Account deleted successfully'),
                            );
                          } else {
                            final err = auth.errorMessage ?? auth.errorCode;
                            AppFeedback.showError(
                              context,
                              err,
                              fallbackMessage: 'Failed to delete account',
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.errorRed,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: isDeleting
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          locale.translate('DELETE ACCOUNT'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildSheetTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool obscure,
    required VoidCallback onToggleObscure,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            color: AppTheme.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          style: GoogleFonts.inter(color: AppTheme.textWhite, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.inter(color: AppTheme.textMuted.withValues(alpha: 0.4), fontSize: 13),
            filled: true,
            fillColor: AppTheme.backgroundBlack,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.white12),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.white12),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.primaryGreen),
            ),
            suffixIcon: IconButton(
              icon: Icon(
                obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: AppTheme.textMuted,
                size: 18,
              ),
              onPressed: onToggleObscure,
            ),
          ),
        ),
      ],
    );
  }
}
