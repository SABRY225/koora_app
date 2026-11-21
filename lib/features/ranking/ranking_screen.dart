import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/ranking_provider.dart';
import '../../core/providers/locale_provider.dart';
import '../../core/services/sound_service.dart';
import '../profile/widgets/avatar_selector_sheet.dart';
import 'package:flutter_animate/flutter_animate.dart';

class RankingScreen extends StatefulWidget {
  const RankingScreen({super.key});

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RankingProvider>().fetchRanking();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ranking = context.watch<RankingProvider>();
    final locale = context.watch<LocaleProvider>();

    if (ranking.isLoading && ranking.leaderboard.isEmpty) {
      return const Scaffold(
        backgroundColor: AppTheme.backgroundBlack,
        body: Center(child: CircularProgressIndicator(color: AppTheme.primaryGreen)),
      );
    }

    final leaderboard = ranking.leaderboard;
    final hasTop3 = leaderboard.length >= 3;
    final top1 = leaderboard.isNotEmpty ? leaderboard[0] : null;
    final top2 = leaderboard.length > 1 ? leaderboard[1] : null;
    final top3 = leaderboard.length > 2 ? leaderboard[2] : null;
    final remainingLeaderboard = hasTop3 ? leaderboard.sublist(3) : leaderboard;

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
              leading: canPop
                  ? IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textWhite, size: 20),
                      onPressed: () {
                        SoundService().playTap();
                        Navigator.pop(context);
                      },
                    )
                  : null,
              automaticallyImplyLeading: false,
              title: Text(
                locale.translate('GLOBAL RANKING'),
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
        onRefresh: () => context.read<RankingProvider>().fetchRanking(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 70,
            bottom: 100,
          ),
          child: Column(
            children: [
              // 1. Top 3 Championship Podium (if at least 3 players exist)
              if (hasTop3 && top1 != null && top2 != null && top3 != null) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: _buildPodium(context, locale, top1, top2, top3),
                ),
                const SizedBox(height: 16),
              ],

              // 2. Personal Sticky Rank Banner
              if (ranking.myRank != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: _buildMyRankBanner(context, locale, ranking.myRank!),
                ).animate().fadeIn(duration: 400.ms),

              const SizedBox(height: 12),

              // 3. Leaderboard Rows (4th and beyond, or all if < 3)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: ListView.separated(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: remainingLeaderboard.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final entry = remainingLeaderboard[index];
                    final rankNumber = hasTop3 ? index + 4 : index + 1;
                    return _buildLeaderboardTile(context, locale, entry, rankNumber)
                        .animate()
                        .fadeIn(duration: 300.ms, delay: (index * 30).ms);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPodium(
    BuildContext context,
    LocaleProvider locale,
    RankEntry top1,
    RankEntry top2,
    RankEntry top3,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.surfaceCharcoal,
            AppTheme.backgroundBlack.withValues(alpha: 0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.goldAccent.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.goldAccent.withValues(alpha: 0.08),
            blurRadius: 20,
            spreadRadius: 2,
          )
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.emoji_events, color: AppTheme.goldAccent, size: 20),
              const SizedBox(width: 8),
              Text(
                locale.translate('TOP 3 PODIUM'),
                style: GoogleFonts.inter(
                  color: AppTheme.goldAccent,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 2nd Place (Silver - Left)
              Expanded(
                child: _buildPodiumStep(
                  context,
                  locale,
                  user: top2,
                  rank: 2,
                  medal: '🥈',
                  pedestalHeight: 110,
                  accentColor: const Color(0xFFC0C0C0),
                  glowRadius: 10,
                ).animate().slideY(begin: 0.2, end: 0, duration: 500.ms, delay: 100.ms).fadeIn(),
              ),
              const SizedBox(width: 10),

              // 1st Place (Gold - Center)
              Expanded(
                child: _buildPodiumStep(
                  context,
                  locale,
                  user: top1,
                  rank: 1,
                  medal: '👑',
                  pedestalHeight: 145,
                  accentColor: AppTheme.goldAccent,
                  glowRadius: 16,
                  isCenter: true,
                ).animate().slideY(begin: 0.2, end: 0, duration: 600.ms).fadeIn(),
              ),
              const SizedBox(width: 10),

              // 3rd Place (Bronze - Right)
              Expanded(
                child: _buildPodiumStep(
                  context,
                  locale,
                  user: top3,
                  rank: 3,
                  medal: '🥉',
                  pedestalHeight: 90,
                  accentColor: const Color(0xFFCD7F32),
                  glowRadius: 8,
                ).animate().slideY(begin: 0.2, end: 0, duration: 500.ms, delay: 200.ms).fadeIn(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPodiumStep(
    BuildContext context,
    LocaleProvider locale, {
    required RankEntry user,
    required int rank,
    required String medal,
    required double pedestalHeight,
    required Color accentColor,
    required double glowRadius,
    bool isCenter = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Crown or medal indicator
        Text(
          medal,
          style: TextStyle(fontSize: isCenter ? 24 : 18),
        ),
        const SizedBox(height: 4),

        // Avatar with colored glow
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.5),
                blurRadius: glowRadius,
                spreadRadius: 1,
              )
            ],
          ),
          child: UserAvatarView(
            avatarUrl: user.avatarUrl,
            username: user.username,
            radius: isCenter ? 30 : 24,
            showGlow: false,
          ),
        ),
        const SizedBox(height: 8),

        // Username
        Text(
          user.username,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: isCenter ? 14 : 12,
            fontWeight: FontWeight.bold,
            color: AppTheme.textWhite,
          ),
        ),
        const SizedBox(height: 2),

        // Points
        Text(
          '${user.rankingPoints.toInt()} ${locale.translate('PTS')}',
          style: GoogleFonts.inter(
            fontSize: isCenter ? 12 : 11,
            fontWeight: FontWeight.bold,
            color: accentColor,
          ),
        ),
        const SizedBox(height: 8),

        // Pedestal Box
        Container(
          height: pedestalHeight,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                accentColor.withValues(alpha: 0.35),
                accentColor.withValues(alpha: 0.1),
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            border: Border.all(color: accentColor.withValues(alpha: 0.6), width: 1.5),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '#$rank',
                style: GoogleFonts.oswald(
                  fontSize: isCenter ? 36 : 28,
                  fontWeight: FontWeight.w900,
                  color: accentColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMyRankBanner(BuildContext context, LocaleProvider locale, RankEntry myRank) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryGreen.withValues(alpha: 0.2),
            AppTheme.surfaceCharcoal,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryGreen.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          UserAvatarView(
            avatarUrl: myRank.avatarUrl,
            username: myRank.username,
            radius: 22,
            showGlow: false,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  locale.translate('YOUR RANK'),
                  style: GoogleFonts.inter(
                    color: AppTheme.primaryGreen,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  myRank.username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppTheme.textWhite,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '#${myRank.globalRank}',
                style: GoogleFonts.oswald(
                  color: AppTheme.textWhite,
                  fontWeight: FontWeight.bold,
                  fontSize: 26,
                  height: 1,
                ),
              ),
              Text(
                '${myRank.rankingPoints.toInt()} ${locale.translate('PTS')}',
                style: GoogleFonts.inter(
                  color: AppTheme.primaryGreen,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardTile(BuildContext context, LocaleProvider locale, RankEntry entry, int rankNumber) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceCharcoal,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 32,
              child: Text(
                '#$rankNumber',
                style: GoogleFonts.oswald(
                  color: AppTheme.textMuted,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(width: 10),
            UserAvatarView(
              avatarUrl: entry.avatarUrl,
              username: entry.username,
              radius: 18,
              showGlow: false,
            ),
          ],
        ),
        title: Text(
          entry.username,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            color: AppTheme.textWhite,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        trailing: Text(
          '${entry.rankingPoints.toInt()} ${locale.translate('PTS')}',
          style: GoogleFonts.inter(
            color: AppTheme.primaryGreen,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
