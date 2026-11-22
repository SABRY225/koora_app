import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../network/api_service.dart';
import '../services/sound_service.dart';
import '../utils/token_manager.dart';
import '../models/models.dart' as md;

class DraftProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  IO.Socket? _socket;

  bool _isLoading = false;
  String? _errorMessage;

  String? _gameId;
  String? _status;
  int _currentTurn = 1;
  int _timerSeconds = 30;
  String? _myParticipantId;

  List<dynamic> _participants = [];
  List<dynamic> _turns = [];
  List<dynamic> _selections = [];
  List<md.FootballPlayer> _availablePlayers = [];
  Map<String, dynamic>? _activeTurn;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get status => _status;
  String? get gameId => _gameId;
  int get currentTurn => _currentTurn;
  int get timerSeconds => _timerSeconds;
  String? get myParticipantId => _myParticipantId;
  List<dynamic> get participants => _participants;
  List<dynamic> get turns => _turns;
  List<dynamic> get selections => _selections;
  List<md.FootballPlayer> get availablePlayers => _availablePlayers;
  Map<String, dynamic>? get activeTurn => _activeTurn;

  static md.PlayerPosition parsePosition(dynamic raw) {
    if (raw == null) return md.PlayerPosition.attack;
    final p = raw.toString().toUpperCase();
    if (p.contains('DEF')) return md.PlayerPosition.defense;
    if (p.contains('MID')) return md.PlayerPosition.midfield;
    if (p.contains('GOAL') || p.contains('GK')) return md.PlayerPosition.goalkeeper;
    return md.PlayerPosition.attack;
  }

  bool get isMyTurn {
    if (_activeTurn == null || _myParticipantId == null) return false;
    return _activeTurn?['participantId'] == _myParticipantId;
  }

  String get activePlayerName {
    if (isMyTurn) return 'أنت';
    final p = _participants.firstWhere(
      (part) => part['id'] == _activeTurn?['participantId'],
      orElse: () => null,
    );
    return p?['username'] ?? _activeTurn?['username'] ?? 'الخصم';
  }

  List<md.FootballPlayer> get myTeam {
    if (_myParticipantId == null) return [];
    return _selections
        .where((s) => s['participantId'] == _myParticipantId)
        .map<md.FootballPlayer>((s) {
          final pId = s['playerId']?.toString() ?? '';
          // Check if full player stats are already loaded in available players
          final matched = _availablePlayers.where((p) => p.id == pId);
          if (matched.isNotEmpty) {
            return matched.first;
          }
          final avg = (s['avgPoints'] is num) ? (s['avgPoints'] as num).toDouble() : 50.0;
          final pos = parsePosition(s['playerPosition']);
          final isAttacker = pos == md.PlayerPosition.attack;
          final isMidfielder = pos == md.PlayerPosition.midfield;
          final isDefender = pos == md.PlayerPosition.defense;
          final isGK = pos == md.PlayerPosition.goalkeeper;

          return md.FootballPlayer(
            id: pId,
            name: s['playerName'] ?? '',
            position: pos,
            teamName: s['teamName'] ?? 'Club',
            teamLogo: s['photoUrl'] ?? 'https://media.api-sports.io/football/players/default.png',
            points: avg,
            rating: (70 + (avg / 100) * 25).round().clamp(72, 96),
            goals: isAttacker ? (avg * 0.25).round().clamp(1, 40) : (avg * 0.1).round(),
            assists: isAttacker ? (avg * 0.12).round() : isMidfielder ? (avg * 0.22).round().clamp(1, 30) : (avg * 0.05).round(),
            passes: isMidfielder ? (avg * 16).round() : isDefender ? (avg * 12).round() : (avg * 8).round(),
            tackles: isDefender ? (avg * 0.9).round().clamp(2, 50) : (avg * 0.5).round(),
            cleanSheet: (isDefender || isGK) ? (avg * 0.18).round().clamp(1, 20) : 0,
            saves: isGK ? (avg * 1.4).round().clamp(3, 80) : 0,
            bigChances: isAttacker ? (avg * 0.2).round() : (avg * 0.15).round(),
            yellowCards: (avg * 0.04).round().clamp(1, 10),
            redCards: avg > 70 ? 0 : 1,
          );
        })
        .toList();
  }

  Timer? _localTimer;

  Future<void> connectAndJoin(String gameId, String userId) async {
    _gameId = gameId;
    final token = await TokenManager.getToken();

    // Fetch initial draft state and game participants
    await fetchDraftState();

    // Determine my participant ID
    if (_participants.isNotEmpty && userId.isNotEmpty) {
      final me = _participants.firstWhere(
        (p) => p['userId'] == userId,
        orElse: () => null,
      );
      if (me != null) {
        _myParticipantId = me['id'];
        notifyListeners();
      }
    }

    // Connect to Socket.IO namespace /game (with fallback support)
    try {
      final socketUri = '${ApiService.socketUrl}/game';
      _socket = IO.io(
        socketUri,
        IO.OptionBuilder()
            .setTransports(['websocket', 'polling'])
            .setAuth({'token': token})
            .enableAutoConnect()
            .enableReconnection()
            .build(),
      );

      _socket?.onConnect((_) {
        debugPrint('[Socket.IO] Connected to $socketUri');
        _socket?.emit('game:join-room', {'gameId': gameId});
        _socket?.emit('join:room', gameId);
      });

      _socket?.on('game:draft-start', (data) {
        debugPrint('[Socket.IO] draft-start: $data');
        _status = data['status'] ?? 'DRAFTING';
        _currentTurn = data['currentTurn'] ?? 1;
        _startLocalTimer(data['expiresAt']);
        fetchDraftState();
      });

      _socket?.on('game:draft-turn', (data) {
        debugPrint('[Socket.IO] draft-turn: $data');
        _currentTurn = data['turnNumber'] ?? _currentTurn;
        _activeTurn = Map<String, dynamic>.from(data as Map);
        _startLocalTimer(data['expiresAt']);

        // If it just became my turn, play alert sound
        if (data['participantId'] == _myParticipantId) {
          SoundService().playWhistle();
        }

        notifyListeners();
      });

      _socket?.on('game:player-selected', (data) {
        debugPrint('[Socket.IO] player-selected: $data');
        SoundService().playDraftPick();
        fetchDraftState();
      });

      _socket?.on('game:auto-pick', (data) {
        debugPrint('[Socket.IO] auto-pick: $data');
        SoundService().playDraftPick();
        fetchDraftState();
      });

      _socket?.on('game:draft-completed', (data) {
        debugPrint('[Socket.IO] draft-completed: $data');
        _status = data['status'] ?? 'LIVE';
        _localTimer?.cancel();
        SoundService().playWhistle();
        notifyListeners();
      });

      _socket?.connect();
    } catch (e) {
      debugPrint('[Socket.IO Error] $e');
    }
  }

  void _startLocalTimer(String? expiresAtStr) {
    _localTimer?.cancel();
    if (expiresAtStr == null) return;

    try {
      final expiresAt = DateTime.parse(expiresAtStr).toLocal();
      final initialDiff = expiresAt.difference(DateTime.now()).inSeconds;
      _timerSeconds = initialDiff > 0 ? initialDiff : 0;
      notifyListeners();

      _localTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        final now = DateTime.now();
        final diff = expiresAt.difference(now).inSeconds;
        if (diff > 0) {
          _timerSeconds = diff;
          notifyListeners();
        } else {
          _timerSeconds = 0;
          timer.cancel();
          notifyListeners();
        }
      });
    } catch (_) {}
  }

  void disconnect() {
    _localTimer?.cancel();
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }

  Future<void> fetchDraftState() async {
    if (_gameId == null) return;
    try {
      final response = await _apiService.get('/games/$_gameId/draft');
      final data = response['data'];
      if (data == null) return;

      _status = data['status'];
      _currentTurn = data['currentDraftTurn'] ?? 1;
      _turns = data['turns'] ?? [];
      _selections = data['selections'] ?? [];
      _participants = data['participants'] ?? [];

      final activeTurnData = data['activeTurn'];
      if (activeTurnData != null) {
        _activeTurn = Map<String, dynamic>.from(activeTurnData as Map);
        _startLocalTimer(activeTurnData['expiresAt']);
      }

      final rawPlayers = data['availablePlayers'] as List? ?? [];
      _availablePlayers = rawPlayers.map<md.FootballPlayer>((p) => md.FootballPlayer(
        id: p['id'].toString(),
        name: p['name'] ?? 'Player',
        position: parsePosition(p['position']),
        teamName: p['teamName'] ?? 'Team',
        teamLogo: p['teamLogo'] ?? p['photoUrl'] ?? '',
        points: (p['avgPoints'] is num) ? (p['avgPoints'] as num).toDouble() : 0.0,
        rating: (p['rating'] is num) ? (p['rating'] as num).toInt() : 80,
        goals: (p['goals'] is num) ? (p['goals'] as num).toInt() : 0,
        assists: (p['assists'] is num) ? (p['assists'] as num).toInt() : 0,
        passes: (p['passes'] is num) ? (p['passes'] as num).toInt() : 0,
        tackles: (p['tackles'] is num) ? (p['tackles'] as num).toInt() : 0,
        cleanSheet: (p['cleanSheet'] is num) ? (p['cleanSheet'] as num).toInt() : 0,
        saves: (p['saves'] is num) ? (p['saves'] as num).toInt() : 0,
        bigChances: (p['bigChances'] is num) ? (p['bigChances'] as num).toInt() : 0,
        yellowCards: (p['yellowCards'] is num) ? (p['yellowCards'] as num).toInt() : 0,
        redCards: (p['redCards'] is num) ? (p['redCards'] as num).toInt() : 0,
      )).toList();

      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<bool> selectPlayer(String playerId) async {
    if (_gameId == null) return false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      SoundService().playDraftPick();
      await _apiService.post('/games/$_gameId/draft/select', {
        'playerId': playerId,
        'turnNumber': _currentTurn.toString(),
      });

      _isLoading = false;
      await fetchDraftState();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '').trim();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    disconnect();
    super.dispose();
  }
}
