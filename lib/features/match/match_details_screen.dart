import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/models/models.dart' as md;
import '../../core/theme/app_theme.dart';
import '../../core/network/api_service.dart';
import '../../core/providers/locale_provider.dart';
import '../../core/providers/app_state_provider.dart';
import '../../core/providers/wallet_provider.dart';
import '../draft/draft_screen.dart';
import 'game_lobby_screen.dart';
import '../../core/services/sound_service.dart';
import '../../core/utils/app_feedback.dart';
import '../../core/widgets/club_badge.dart';

class MatchDetailsScreen extends StatefulWidget {
  final md.Match match;

  const MatchDetailsScreen({super.key, required this.match});

  @override
  State<MatchDetailsScreen> createState() => _MatchDetailsScreenState();
}

class _MatchDetailsScreenState extends State<MatchDetailsScreen> {
  bool _isJoining = false;
  late md.Match _currentMatch;
  Timer? _detailPollingTimer;

  @override
  void initState() {
    super.initState();
    _currentMatch = widget.match;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppStateProvider>().fetchUserProfile();
      _fetchLatestMatch();
    });
    // Auto-refresh match live score and time every 10 seconds
    _detailPollingTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      _fetchLatestMatch();
    });
  }

  @override
  void dispose() {
    _detailPollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchLatestMatch() async {
    try {
      final res = await ApiService().get('/matches/${widget.match.id}');
      if (res['data'] != null && mounted) {
        final data = res['data'];
        final comp = data['competition'] ?? {};
        final home = data['homeTeam'] ?? {};
        final away = data['awayTeam'] ?? {};
        final status = (data['status'] ?? 'SCHEDULED').toString().toUpperCase();

        setState(() {
          _currentMatch = md.Match(
            id: data['id']?.toString() ?? widget.match.id,
            competitionId: data['competitionId']?.toString() ?? widget.match.competitionId,
            competition: comp['name'] ?? widget.match.competition,
            homeTeamId: data['homeTeamId']?.toString() ?? widget.match.homeTeamId,
            homeTeam: home['name'] ?? widget.match.homeTeam,
            homeLogo: home['logoUrl'] ?? widget.match.homeLogo,
            awayTeamId: data['awayTeamId']?.toString() ?? widget.match.awayTeamId,
            awayTeam: away['name'] ?? widget.match.awayTeam,
            awayLogo: away['logoUrl'] ?? widget.match.awayLogo,
            matchTime: data['startTime'] ?? widget.match.matchTime,
            isLive: status == 'LIVE' || status == 'IN_PLAY' || status == '1H' || status == '2H' || status == 'HALFTIME' || status == 'HT',
            homeScore: data['homeScore'] ?? 0,
            awayScore: data['awayScore'] ?? 0,
            liveMinute: data['elapsed']?.toString() ?? '',
            status: status,
          );
        });
      }
    } catch (_) {}
  }

  String _formatMatchTime(String rawTime) {
    try {
      final dt = DateTime.parse(rawTime).toLocal();
      final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${months[dt.month - 1]} ${dt.day}, ${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
    } catch (_) {
      return rawTime;
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final appState = context.watch<AppStateProvider>();
    final userCoins = appState.currentUser?.coins ?? 0;
    final hasEnoughCoins = userCoins >= 500;

    return Scaffold(
      backgroundColor: AppTheme.backgroundBlack,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textWhite, size: 20),
          onPressed: () {
            SoundService().playTap();
            Navigator.pop(context);
          },
        ),
        title: Text(
          locale.translate('MATCH DETAILS'),
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppTheme.textWhite,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Match Header Card
            _buildMatchHeader(context, locale).animate().fadeIn(duration: 350.ms).slideY(begin: -0.1, end: 0),
            const SizedBox(height: 16),

            // 2. User Balance Status Card
            _buildBalanceCard(context, locale, userCoins, hasEnoughCoins).animate().fadeIn(delay: 100.ms),
            const SizedBox(height: 16),

            // 3. Prize Pool Card
            _buildPrizePoolCard(context, locale).animate().fadeIn(delay: 200.ms),
            const SizedBox(height: 16),

            // 4. Room Rules & Draft Details
            _buildRulesCard(context, locale).animate().fadeIn(delay: 300.ms),
            const SizedBox(height: 32),

            // 5. Join Game CTA
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _isJoining ? null : () => _handleJoinGame(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: AppTheme.surfaceObsidian,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 6,
                ),
                child: _isJoining
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(color: AppTheme.surfaceObsidian, strokeWidth: 2.5),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.sports_soccer, size: 22),
                          const SizedBox(width: 8),
                          Text(
                            locale.translate('JOIN GAME ROOM'),
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
              ),
            ).animate().fadeIn(delay: 400.ms).scale(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildMatchHeader(BuildContext context, LocaleProvider locale) {
    final match = _currentMatch;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCharcoal,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: match.isLive ? AppTheme.primaryGreen.withValues(alpha: 0.5) : Colors.white12,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: match.isLive ? AppTheme.primaryGreen.withValues(alpha: 0.15) : Colors.black26,
            blurRadius: 16,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Column(
        children: [
          // Competition and Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  match.competition.isNotEmpty ? match.competition : 'TOURNAMENT',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
              if (match.isLive)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.errorRed.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.errorRed.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppTheme.errorRed,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${locale.translate('LIVE')} ${match.liveMinute}\'',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textWhite,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Row(
                  children: [
                    const Icon(Icons.schedule, color: AppTheme.textMuted, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      _formatMatchTime(match.matchTime),
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 20),

          // Team Clashes
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Home Team
              Expanded(
                child: Column(
                  children: [
                    ClubBadge(teamName: match.homeTeam, logoUrl: match.homeLogo, radius: 32, showGlow: true),
                    const SizedBox(height: 10),
                    Text(
                      match.homeTeam,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textWhite,
                      ),
                    ),
                  ],
                ),
              ),

              // Score / VS
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: match.isLive
                    ? Column(
                        children: [
                          Text(
                            '${match.homeScore} - ${match.awayScore}',
                            style: GoogleFonts.oswald(
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.primaryGreen,
                              letterSpacing: 2,
                            ),
                          ),
                          Text(
                            locale.translate('LIVE'),
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textMuted,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      )
                    : Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.backgroundBlack,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Text(
                          locale.translate('VS'),
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ),
              ),

              // Away Team
              Expanded(
                child: Column(
                  children: [
                    ClubBadge(teamName: match.awayTeam, logoUrl: match.awayLogo, radius: 32, showGlow: true),
                    const SizedBox(height: 10),
                    Text(
                      match.awayTeam,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textWhite,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard(BuildContext context, LocaleProvider locale, int coins, bool hasEnough) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCharcoal,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasEnough ? AppTheme.goldAccent.withValues(alpha: 0.3) : AppTheme.errorRed.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(Icons.monetization_on, color: AppTheme.goldAccent, size: 28),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    locale.translate('YOUR BALANCE'),
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$coins ${locale.translate('COINS')}',
                    style: GoogleFonts.oswald(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: hasEnough ? AppTheme.goldAccent : AppTheme.errorRed,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (!hasEnough)
            ElevatedButton.icon(
              onPressed: () => _simulateAdAndReward(context),
              icon: const Icon(Icons.play_circle_filled, size: 16, color: AppTheme.surfaceObsidian),
              label: Text(
                '+500',
                style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.goldAccent,
                foregroundColor: AppTheme.surfaceObsidian,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '✓ Ready',
                style: GoogleFonts.inter(
                  color: AppTheme.primaryGreen,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPrizePoolCard(BuildContext context, LocaleProvider locale) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCharcoal,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events, color: AppTheme.goldAccent, size: 20),
              const SizedBox(width: 8),
              Text(
                locale.translate('PRIZE POOL'),
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textWhite,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildPrizeRow('🥇 ${locale.translate('1st Place')}', '+1000 Coins & +3 RP', AppTheme.goldAccent),
          const Divider(color: Colors.white10, height: 16),
          _buildPrizeRow('🥈 ${locale.translate('2nd Place')}', '+500 Coins & +1 RP', const Color(0xFFC0C0C0)),
          const Divider(color: Colors.white10, height: 16),
          _buildPrizeRow('🥉 ${locale.translate('3rd & 4th Place')}', '0 Coins', AppTheme.textMuted),
        ],
      ),
    );
  }

  Widget _buildPrizeRow(String label, String reward, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.textWhite,
          ),
        ),
        Text(
          reward,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildRulesCard(BuildContext context, LocaleProvider locale) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCharcoal,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, color: AppTheme.primaryGreen, size: 20),
              const SizedBox(width: 8),
              Text(
                locale.translate('RULES & DRAFT'),
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textWhite,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildRuleItem(Icons.group, locale.translate('Snake Draft (4 Players)')),
          const SizedBox(height: 10),
          _buildRuleItem(Icons.timer, locale.translate('30 Seconds Per Turn')),
          const SizedBox(height: 10),
          _buildRuleItem(Icons.monetization_on, locale.translate('Entry: 500 Coins')),
        ],
      ),
    );
  }

  Widget _buildRuleItem(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppTheme.textMuted),
        const SizedBox(width: 10),
        Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 13,
            color: AppTheme.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Future<void> _handleJoinGame(BuildContext context) async {
    final appState = context.read<AppStateProvider>();
    await appState.fetchUserProfile();

    if (appState.currentUser == null || appState.currentUser!.coins < 500) {
      _showOutOfCoinsDialog(context);
      return;
    }

    setState(() {
      _isJoining = true;
    });

    try {
      final apiService = ApiService();

      // Check if we already joined an active game or if an open room exists
      final gamesRes = await apiService.get('/games');
      final games = gamesRes['data'] as List? ?? [];

      String? existingJoinedGameId;
      String? openWaitingGameId;

      for (var g in games) {
        if (g['fixtureId'] == widget.match.id) {
          if (g['hasJoined'] == true && g['status'] != 'CANCELLED' && g['status'] != 'FINISHED') {
            existingJoinedGameId = g['id'];
            break;
          } else if (g['status'] == 'WAITING' && (g['currentParticipantCount'] ?? 0) < 4) {
            openWaitingGameId ??= g['id'];
          }
        }
      }

      String gameId;
      if (existingJoinedGameId != null) {
        gameId = existingJoinedGameId;
      } else {
        if (!context.mounted) return;
        final bool? confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) {
            final loc = ctx.watch<LocaleProvider>();
            return AlertDialog(
              backgroundColor: AppTheme.surfaceCharcoal,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  const Icon(Icons.monetization_on, color: AppTheme.goldAccent, size: 24),
                  const SizedBox(width: 8),
                  Text(
                    loc.translate('CONFIRM_ENTRY'),
                    style: const TextStyle(color: AppTheme.textWhite, fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ],
              ),
              content: Text(
                loc.translate('CONFIRM_ENTRY_DESC'),
                style: const TextStyle(color: AppTheme.textMuted, height: 1.5, fontSize: 14),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(loc.translate('CANCEL'), style: const TextStyle(color: AppTheme.textMuted)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: AppTheme.backgroundBlack,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(loc.translate('CONFIRM & JOIN'), style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );

        if (confirmed != true) {
          setState(() {
            _isJoining = false;
          });
          return;
        }

        SoundService().playWhistle();

        // If an open room exists, join it. Otherwise create a new room.
        if (openWaitingGameId != null) {
          gameId = openWaitingGameId;
        } else {
          final createRes = await apiService.post('/games', {
            'fixtureId': widget.match.id,
            'entryFee': '500',
          });
          gameId = createRes['data']['id'];
        }

        // Join the Game Room
        final joinRes = await apiService.post('/games/$gameId/join', {});

        final remainingBalance = joinRes['data']?['remainingBalance'];
        if (remainingBalance != null) {
          appState.updateCoinsOptimistically(remainingBalance);
        } else {
          await appState.fetchUserProfile();
        }
      }

      // Navigate to draft screen if room has 4 players (status DRAFTING), else lobby
      if (context.mounted) {
        final gameDetailsRes = await apiService.get('/games/$gameId');
        final currentStatus = gameDetailsRes['data']?['status'];
        final participantsCount = (gameDetailsRes['data']?['participants'] as List?)?.length ?? 0;

        if (context.mounted) {
          if (currentStatus == 'DRAFTING' || participantsCount >= 4) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => DraftScreen(match: widget.match, gameId: gameId)),
            );
          } else {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => GameLobbyScreen(match: widget.match, gameId: gameId)),
            );
          }
        }
      }
    } catch (e) {
      if (context.mounted) {
        AppFeedback.showError(
          context,
          e,
          fallbackMessage: 'Failed to join game:',
        );
      }
    } finally {
      if (context.mounted) {
        setState(() {
          _isJoining = false;
        });
      }
    }
  }

  void _showOutOfCoinsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        final locale = ctx.watch<LocaleProvider>();
        return AlertDialog(
          backgroundColor: AppTheme.surfaceCharcoal,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(locale.translate('Out of Coins'), style: const TextStyle(color: AppTheme.textWhite, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.videocam, size: 48, color: AppTheme.goldAccent),
              const SizedBox(height: 16),
              Text(
                locale.translate('Watch a short video and get 500 Coins to play your next game.'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textMuted),
              ),
              const SizedBox(height: 16),
              Text(locale.translate('500 COINS REWARD'), style: const TextStyle(color: AppTheme.goldAccent, fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(locale.translate('Maybe Later'), style: const TextStyle(color: AppTheme.textMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.goldAccent,
                foregroundColor: AppTheme.surfaceObsidian,
              ),
              onPressed: () {
                Navigator.pop(ctx);
                _simulateAdAndReward(context);
              },
              child: Text(locale.translate('WATCH 30s AD')),
            ),
          ],
        );
      },
    );
  }

  void _simulateAdAndReward(BuildContext context) {
    AppFeedback.showInfo(context, 'Watching ad...');
    Future.delayed(const Duration(seconds: 2), () async {
      if (!context.mounted) return;
      final success = await context.read<WalletProvider>().addRewardCoins(500);
      if (!context.mounted) return;
      if (success) {
        await context.read<AppStateProvider>().fetchUserProfile();
        if (context.mounted) {
          AppFeedback.showSuccess(context, '+500 Coins added! You can now join the game.');
        }
      } else {
        final err = context.read<WalletProvider>().errorMessage;
        AppFeedback.showError(context, err, fallbackMessage: 'Failed to claim reward:');
      }
    });
  }
}
