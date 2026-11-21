import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/app_state_provider.dart';
import '../../core/providers/wallet_provider.dart';
import '../../core/providers/locale_provider.dart';
import '../../core/providers/ad_provider.dart';
import '../../core/models/models.dart';
import '../ads/full_screen_video_ad_screen.dart';
import '../../core/services/sound_service.dart';
import '../../core/utils/app_feedback.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshData();
    });
  }

  Future<void> _refreshData() async {
    await Future.wait([
      context.read<AppStateProvider>().fetchUserProfile(),
      context.read<WalletProvider>().fetchTransactions(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final user = appState.currentUser ??
        User(
          id: '',
          username: 'Player',
          avatarUrl: 'assets/avatars/avatar_1.png',
          coins: 0,
          globalRank: 1,
          rankingPoints: 1000,
          totalGames: 0,
          wins: 0,
          totalCoinsEarned: 0,
        );
    final walletProvider = context.watch<WalletProvider>();
    final locale = context.watch<LocaleProvider>();

    if (appState.isLoading && appState.currentUser == null) {
      return const Scaffold(
        backgroundColor: AppTheme.backgroundBlack,
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.primaryGreen),
        ),
      );
    }

    final canPop = Navigator.canPop(context);

    return Scaffold(
      backgroundColor: AppTheme.backgroundBlack,
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60.0),
        child: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: AppBar(
              backgroundColor: AppTheme.backgroundBlack.withValues(alpha: 0.8),
              elevation: 0,
              automaticallyImplyLeading: false,
              leading: canPop
                  ? IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textWhite, size: 20),
                      onPressed: () {
                        SoundService().playTap();
                        Navigator.pop(context);
                      },
                    )
                  : null,
              title: Text(
                locale.translate('WALLET'),
                style: GoogleFonts.inter(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.textWhite,
                  letterSpacing: -0.5,
                ),
              ),
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        color: AppTheme.primaryGreen,
        backgroundColor: AppTheme.surfaceCharcoal,
        onRefresh: _refreshData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 75,
            left: 16,
            right: 16,
            bottom: 100,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Balance Hero Card
              _buildBalanceHero(context, locale, user.coins).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.96, 0.96), end: const Offset(1, 1)),
              const SizedBox(height: 20),

              // 2. Watch Ad CTA Button
              _buildWatchAdButton(context, locale).animate().fadeIn(delay: 150.ms),
              const SizedBox(height: 28),

              // 3. Transactions Section Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    locale.translate('TRANSACTION HISTORY'),
                    style: GoogleFonts.inter(
                      color: AppTheme.textWhite,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      letterSpacing: 0.8,
                    ),
                  ),
                  Text(
                    '${walletProvider.transactions.length}',
                    style: GoogleFonts.inter(
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 4. Transactions List
              if (walletProvider.transactions.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceCharcoal,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(Icons.receipt_long, size: 48, color: AppTheme.textMuted),
                        const SizedBox(height: 12),
                        Text(
                          locale.translate('No transactions yet'),
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ListView.separated(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: walletProvider.transactions.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final t = walletProvider.transactions[index];
                    return _buildTransactionCard(context, locale, t).animate().fadeIn(duration: 250.ms, delay: (index * 25).ms);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBalanceHero(BuildContext context, LocaleProvider locale, int coins) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.surfaceCharcoal,
            const Color(0xFF1E212B),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.goldAccent.withValues(alpha: 0.35), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppTheme.goldAccent.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.goldAccent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.monetization_on, size: 48, color: AppTheme.goldAccent),
          ),
          const SizedBox(height: 12),
          Text(
            '$coins',
            style: GoogleFonts.oswald(
              fontSize: 54,
              color: AppTheme.goldAccent,
              fontWeight: FontWeight.bold,
              height: 1.1,
              letterSpacing: 1,
            ),
          ),
          Text(
            locale.translate('COINS'),
            style: GoogleFonts.inter(
              color: AppTheme.textMuted,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWatchAdButton(BuildContext context, LocaleProvider locale) {
    return ElevatedButton.icon(
      onPressed: () => _playRewardedAd(context),
      icon: const Icon(Icons.play_circle_fill, color: AppTheme.surfaceObsidian, size: 24),
      label: Text(
        locale.translate('WATCH AD FOR +500 COINS'),
        style: GoogleFonts.inter(
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          fontSize: 14,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppTheme.goldAccent,
        foregroundColor: AppTheme.surfaceObsidian,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(vertical: 16),
        elevation: 6,
      ),
    );
  }

  Widget _buildTransactionCard(BuildContext context, LocaleProvider locale, Transaction t) {
    final isPositive = t.amount > 0;
    
    // Choose appropriate category icon and accent
    IconData icon;
    Color iconColor;
    final upperType = t.type.toUpperCase();

    if (upperType.contains('WELCOME')) {
      icon = Icons.card_giftcard;
      iconColor = const Color(0xFFAB47BC);
    } else if (upperType.contains('AD') || upperType.contains('REWARDED')) {
      icon = Icons.ondemand_video;
      iconColor = AppTheme.goldAccent;
    } else if (upperType.contains('ENTRY')) {
      icon = Icons.sports_soccer;
      iconColor = const Color(0xFF42A5F5);
    } else if (upperType.contains('GAME_REWARD') || upperType.contains('WIN')) {
      icon = Icons.emoji_events;
      iconColor = AppTheme.primaryGreen;
    } else if (upperType.contains('REFUND')) {
      icon = Icons.replay;
      iconColor = const Color(0xFF26A69A);
    } else {
      icon = isPositive ? Icons.add_circle_outline : Icons.remove_circle_outline;
      iconColor = isPositive ? AppTheme.primaryGreen : AppTheme.errorRed;
    }

    String title = locale.translate(t.type);
    if (title == t.type) {
      title = locale.translate(t.description);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCharcoal,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 22, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textWhite,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  _formatDate(t.createdAt),
                  style: GoogleFonts.inter(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Text(
            isPositive ? '+${t.amount}' : '${t.amount}',
            style: GoogleFonts.oswald(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: isPositive ? AppTheme.primaryGreen : AppTheme.errorRed,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String rawDate) {
    try {
      final local = DateTime.parse(rawDate).toLocal();
      final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${months[local.month - 1]} ${local.day}, ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return rawDate;
    }
  }

  void _playRewardedAd(BuildContext context) async {
    final adProvider = context.read<AdProvider>();
    final ad = await adProvider.getRandomAd();

    if (!context.mounted) return;

    if (ad == null) {
      AppFeedback.showError(context, 'No active ads available right now.');
      return;
    }

    final user = context.read<AppStateProvider>().currentUser;
    final isAdmin = user?.isAdmin == true;

    final completed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => FullScreenVideoAdScreen(ad: ad, isPreview: isAdmin),
      ),
    );

    if (completed == true && mounted && !isAdmin) {
      SoundService().playCoin();
      await _refreshData();
      if (!context.mounted) return;
      AppFeedback.showSuccess(context, '+500 Coins added!');
    }
  }
}
