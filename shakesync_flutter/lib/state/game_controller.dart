import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shakesync_client/shakesync_client.dart';

import '../services/shake_detector.dart';

/// Current real-time stream connection state for the active room.
enum ConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
}

/// Top-level route state managed by [GameController].
enum AppView {
  home,
  lobby,
  battle,
  results,
  leaderboard,
}

/// Coordinates ShakeSync room state, Serverpod streaming, accelerometer input,
/// and persistent leaderboard reads.
class GameController extends ChangeNotifier {
  GameController({
    required this.client,
    ShakeDetector? shakeDetector,
  }) : _shakeDetector = shakeDetector ?? ShakeDetector();

  final Client client;
  final ShakeDetector _shakeDetector;

  static const List<int> durationPresets = [15, 20, 30];

  AppView _view = AppView.home;
  AppView _previousViewBeforeLeaderboard = AppView.home;

  String _nickname = '';
  int _selectedDuration = 20;
  MatchEvent? _currentEvent;
  int _matchDurationSeconds = 20;

  bool _isBusy = false;
  String? _errorMessage;
  ConnectionStatus _connectionStatus = ConnectionStatus.disconnected;
  SensorAvailability _sensorAvailability = SensorAvailability.idle;

  int _shakePulseToken = 0;
  int _lastShakeIntensity = 1;
  DateTime _lastLocalShakeAt = DateTime.fromMillisecondsSinceEpoch(0);
  int _inFlightShakes = 0;

  StreamSubscription<MatchEvent>? _roomSubscription;
  Timer? _reconnectTimer;
  int _reconnectAttempts = 0;
  bool _intentionalDisconnect = false;

  List<GameRoom> _leaderboard = [];
  bool _leaderboardLoading = false;
  String? _leaderboardError;

  AppView get view => _view;
  String get nickname => _nickname;
  int get selectedDuration => _selectedDuration;
  MatchEvent? get currentEvent => _currentEvent;
  int get matchDurationSeconds => _matchDurationSeconds;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;
  ConnectionStatus get connectionStatus => _connectionStatus;
  SensorAvailability get sensorAvailability => _sensorAvailability;
  int get shakePulseToken => _shakePulseToken;
  int get lastShakeIntensity => _lastShakeIntensity;

  List<GameRoom> get leaderboard => _leaderboard;
  bool get leaderboardLoading => _leaderboardLoading;
  String? get leaderboardError => _leaderboardError;

  String? get activeRoomCode => _currentEvent?.roomCode;

  bool get isHost {
    final event = _currentEvent;
    if (event == null || _nickname.isEmpty) return false;
    final lower = _nickname.toLowerCase();
    return event.players.any(
      (player) => player.nickname.toLowerCase() == lower && player.isHost,
    );
  }

  RoomPlayer? get currentPlayer {
    final event = _currentEvent;
    if (event == null || _nickname.isEmpty) return null;
    final lower = _nickname.toLowerCase();
    for (final player in event.players) {
      if (player.nickname.toLowerCase() == lower) return player;
    }
    return null;
  }

  void setSelectedDuration(int seconds) {
    if (_selectedDuration == seconds) return;
    _selectedDuration = seconds;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> createRoom(String rawNickname) async {
    final cleanName = _validateNicknameLocal(rawNickname);
    if (cleanName == null) return;

    await _runBusyAction(() async {
      final event = await client.shakeSync.createRoom(
        cleanName,
        durationSeconds: _selectedDuration,
      );
      _nickname = cleanName;
      _matchDurationSeconds = _selectedDuration;
      _applyEvent(event, force: true);
      _subscribeToRoom(event.roomCode);
    });
  }

  Future<void> joinRoom(String rawCode, String rawNickname) async {
    final cleanName = _validateNicknameLocal(rawNickname);
    if (cleanName == null) return;

    final cleanCode = rawCode.trim();
    if (!RegExp(r'^\d{4}$').hasMatch(cleanCode)) {
      _setError('Enter the 4-digit room code from the host screen.');
      return;
    }

    await _runBusyAction(() async {
      final event = await client.shakeSync.joinRoom(cleanCode, cleanName);
      _nickname = cleanName;
      _matchDurationSeconds = event.remainingSeconds > 0
          ? event.remainingSeconds
          : _selectedDuration;
      _applyEvent(event, force: true);
      _subscribeToRoom(event.roomCode);
    });
  }

  Future<void> startMatch() async {
    final roomCode = activeRoomCode;
    if (roomCode == null || _isBusy) return;

    await _runBusyAction(() async {
      final event = await client.shakeSync.startMatch(roomCode);
      if (event.remainingSeconds > _matchDurationSeconds) {
        _matchDurationSeconds = event.remainingSeconds;
      }
      _applyEvent(event);
    });
  }

  Future<void> rematchAsNewRoom() async {
    if (_nickname.isEmpty) {
      leaveRoom();
      return;
    }
    final duration = _matchDurationSeconds;
    _stopSensorsAndStream();
    _selectedDuration = duration;
    await createRoom(_nickname);
  }

  /// Sends a shake event from either the accelerometer or manual tap/key input.
  Future<void> triggerShake({
    int intensity = 2,
    bool fromSensor = false,
  }) async {
    final event = _currentEvent;
    if (event == null || event.status != 'live' || _nickname.isEmpty) return;

    final clampedIntensity = intensity.clamp(1, 5);
    final now = DateTime.now();
    // Prevent overwhelming network calls on ultra-rapid desktop key repeat or taps.
    if (!fromSensor &&
        now.difference(_lastLocalShakeAt) < const Duration(milliseconds: 55)) {
      return;
    }
    _lastLocalShakeAt = now;

    // Immediate local visual + tactile feedback while server confirms atomically.
    _shakePulseToken++;
    _lastShakeIntensity = clampedIntensity;
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android)) {
      unawaited(HapticFeedback.lightImpact());
    }
    notifyListeners();

    if (_inFlightShakes >= 6) return;
    _inFlightShakes++;
    try {
      final updated = await client.shakeSync.registerShake(
        event.roomCode,
        _nickname,
        clampedIntensity,
      );
      _applyEvent(updated);
    } on ShakeSyncException catch (e) {
      // Ignore benign races when a final shake lands right as the timer hits 0.
      if (e.code != 'match_ended' && e.code != 'match_not_live') {
        _setError(e.message);
      }
    } catch (_) {
      // Stream reconnect handles transient network drops cleanly.
    } finally {
      _inFlightShakes = (_inFlightShakes - 1).clamp(0, 100);
    }
  }

  Future<void> openLeaderboard() async {
    if (_view != AppView.leaderboard) {
      _previousViewBeforeLeaderboard = _view;
    }
    _view = AppView.leaderboard;
    notifyListeners();
    await loadLeaderboard();
  }

  void closeLeaderboard() {
    _view = _previousViewBeforeLeaderboard;
    notifyListeners();
  }

  Future<void> loadLeaderboard() async {
    _leaderboardLoading = true;
    _leaderboardError = null;
    notifyListeners();

    try {
      _leaderboard = await client.shakeSync.getLeaderboard(limit: 15);
    } on ShakeSyncException catch (e) {
      _leaderboardError = e.message;
    } catch (_) {
      _leaderboardError =
          'Could not load match history. Check your server connection and try again.';
    } finally {
      _leaderboardLoading = false;
      notifyListeners();
    }
  }

  void reconnectRoom() {
    final code = activeRoomCode;
    if (code == null) return;
    _reconnectAttempts = 0;
    _subscribeToRoom(code);
  }

  void leaveRoom() {
    _stopSensorsAndStream();
    _currentEvent = null;
    _errorMessage = null;
    _connectionStatus = ConnectionStatus.disconnected;
    _sensorAvailability = SensorAvailability.idle;
    _view = AppView.home;
    notifyListeners();
  }

  String? _validateNicknameLocal(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleaned.isEmpty) {
      _setError('Enter a nickname before creating or joining a room.');
      return null;
    }
    if (cleaned.length > 20) {
      _setError('Nickname must be 20 characters or fewer.');
      return null;
    }
    return cleaned;
  }

  Future<void> _runBusyAction(Future<void> Function() action) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await action();
    } on ShakeSyncException catch (e) {
      _setError(e.message);
    } catch (_) {
      _setError(
        'Could not reach the ShakeSync server. Confirm it is running and retry.',
      );
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  void _subscribeToRoom(String roomCode) {
    _cancelStreamOnly();
    _intentionalDisconnect = false;
    _connectionStatus = _reconnectAttempts == 0
        ? ConnectionStatus.connecting
        : ConnectionStatus.reconnecting;
    notifyListeners();

    try {
      final stream = client.shakeSync.watchRoom(roomCode);
      _roomSubscription = stream.listen(
        (event) {
          _reconnectAttempts = 0;
          _connectionStatus = ConnectionStatus.connected;
          _applyEvent(event);
        },
        onError: (Object error) {
          if (_intentionalDisconnect) return;
          if (error is ShakeSyncException && error.code == 'room_not_found') {
            _connectionStatus = ConnectionStatus.disconnected;
            _setError(error.message);
            return;
          }
          _scheduleReconnect(roomCode);
        },
        onDone: () {
          if (_intentionalDisconnect) return;
          if (_currentEvent?.status == 'ended') {
            _connectionStatus = ConnectionStatus.connected;
            notifyListeners();
            return;
          }
          _scheduleReconnect(roomCode);
        },
        cancelOnError: false,
      );
    } catch (_) {
      _scheduleReconnect(roomCode);
    }
  }

  void _scheduleReconnect(String roomCode) {
    if (_intentionalDisconnect || activeRoomCode != roomCode) return;
    if (_currentEvent?.status == 'ended') return;

    if (_reconnectAttempts >= 5) {
      _connectionStatus = ConnectionStatus.disconnected;
      notifyListeners();
      return;
    }

    _reconnectAttempts++;
    _connectionStatus = ConnectionStatus.reconnecting;
    notifyListeners();

    final delaySeconds = _reconnectAttempts.clamp(1, 3);
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: delaySeconds), () {
      if (_intentionalDisconnect || activeRoomCode != roomCode) return;
      _subscribeToRoom(roomCode);
    });
  }

  void _applyEvent(MatchEvent next, {bool force = false}) {
    final prev = _currentEvent;

    if (!force && prev != null && prev.roomCode == next.roomCode) {
      final prevRank = _statusOrder(prev.status);
      final nextRank = _statusOrder(next.status);
      // Never regress room lifecycle if an older RPC response returns late.
      if (nextRank < prevRank) return;

      if (prev.status == 'live' && next.status == 'live') {
        final prevTotal = _totalScore(prev.players);
        final nextTotal = _totalScore(next.players);
        // Ignore stale score snapshots arriving after a newer stream event.
        if (nextTotal < prevTotal) {
          return;
        }
      }
    }

    final previousStatus = prev?.status;
    _currentEvent = next;
    _errorMessage = null;

    if (next.status == 'waiting' && next.remainingSeconds > 0) {
      _matchDurationSeconds = next.remainingSeconds;
    } else if (next.remainingSeconds > _matchDurationSeconds) {
      _matchDurationSeconds = next.remainingSeconds;
    }

    if (next.status == 'waiting') {
      if (_view != AppView.leaderboard) _view = AppView.lobby;
      _stopDetector();
    } else if (next.status == 'live') {
      _view = AppView.battle;
      if (previousStatus != 'live' ||
          _sensorAvailability == SensorAvailability.idle) {
        _startDetector();
      }
    } else if (next.status == 'ended') {
      _view = AppView.results;
      _stopDetector();
      _intentionalDisconnect = true;
      _cancelStreamOnly();
      _connectionStatus = ConnectionStatus.connected;
    }

    notifyListeners();
  }

  void _startDetector() {
    _shakeDetector.start(
      onShake: (intensity) {
        unawaited(triggerShake(intensity: intensity, fromSensor: true));
      },
      onAvailabilityChanged: (availability) {
        _sensorAvailability = availability;
        notifyListeners();
      },
    );
  }

  void _stopDetector() {
    _shakeDetector.stop();
  }

  void _cancelStreamOnly() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    final sub = _roomSubscription;
    _roomSubscription = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }
  }

  void _stopSensorsAndStream() {
    _intentionalDisconnect = true;
    _reconnectAttempts = 0;
    _stopDetector();
    _cancelStreamOnly();
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  static int _statusOrder(String status) {
    switch (status) {
      case 'waiting':
        return 0;
      case 'live':
        return 1;
      case 'ended':
        return 2;
      default:
        return -1;
    }
  }

  static int _totalScore(List<RoomPlayer> players) {
    var sum = 0;
    for (final p in players) {
      sum += p.score;
    }
    return sum;
  }

  @override
  void dispose() {
    _stopSensorsAndStream();
    _shakeDetector.dispose();
    super.dispose();
  }
}
