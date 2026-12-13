import 'dart:async';
import 'package:flutter/foundation.dart';
import '../network/api_service.dart';
import '../models/models.dart';

class MatchProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  bool _isLoading = false;
  String? _errorMessage;
  Timer? _pollingTimer;

  List<Match> _liveMatches = [];
  List<Match> _upcomingMatches = [];
  List<Match> _allMatches = [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<Match> get liveMatches => _liveMatches;
  List<Match> get upcomingMatches => _upcomingMatches;
  List<Match> get allMatches => _allMatches;

  /// Starts polling match updates every [interval] (defaults to 10 seconds)
  void startPolling({Duration interval = const Duration(seconds: 10)}) {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(interval, (_) {
      fetchHomeMatches(silent: true);
    });
  }

  /// Stops background polling
  void stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchHomeMatches({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      // Fetch all matches since the backend uses SCHEDULED/LIVE/HALFTIME/FT etc.
      final allRes = await _apiService.get('/matches');
      final allData = (allRes['data'] as List?)?.map((m) => _parseMatch(m)).toList() ?? [];
      _allMatches = allData;
      _liveMatches = allData.where((m) => m.isLive).toList();
      _upcomingMatches = allData.where((m) => 
        m.status == 'SCHEDULED' || m.status == 'NS' || m.status == 'TBD'
      ).toList();
    } catch (e) {
      _errorMessage = e.toString();
      debugPrint('MatchProvider error: $e');
    }

    if (!silent) {
      _isLoading = false;
    }
    notifyListeners();
  }

  Match _parseMatch(Map<String, dynamic> data) {
    final comp = data['competition'] ?? {};
    final home = data['homeTeam'] ?? {};
    final away = data['awayTeam'] ?? {};
    final status = (data['status'] ?? 'SCHEDULED').toString().toUpperCase();

    return Match(
      id: data['id']?.toString() ?? '',
      competitionId: data['competitionId']?.toString() ?? '',
      competition: comp['name'] ?? data['competitionName'] ?? 'Unknown',
      homeTeamId: data['homeTeamId']?.toString() ?? '',
      homeTeam: home['name'] ?? data['homeTeamName'] ?? 'Home',
      homeLogo: home['logoUrl'] ?? data['homeTeamLogo'] ?? 'https://via.placeholder.com/150',
      awayTeamId: data['awayTeamId']?.toString() ?? '',
      awayTeam: away['name'] ?? data['awayTeamName'] ?? 'Away',
      awayLogo: away['logoUrl'] ?? data['awayTeamLogo'] ?? 'https://via.placeholder.com/150',
      matchTime: data['startTime'] ?? data['fixtureDate'] ?? '',
      isLive: status == 'LIVE' || status == 'IN_PLAY' || status == '1H' || status == '2H' || status == 'HALFTIME' || status == 'HT',
      homeScore: data['homeScore'] ?? 0,
      awayScore: data['awayScore'] ?? 0,
      liveMinute: data['elapsed']?.toString() ?? '',
      status: status,
    );
  }
}
