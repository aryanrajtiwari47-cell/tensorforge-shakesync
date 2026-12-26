import 'dart:async';
import 'dart:math';

import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';

/// Room lifecycle status values stored on [GameRoom.status].
class RoomStatus {
  static const String waiting = 'waiting';
  static const String live = 'live';
  static const String ended = 'ended';
}

/// Real-time multiplayer ShakeSync endpoint backed by PostgreSQL and
/// Serverpod message streams.
class ShakeSyncEndpoint extends Endpoint {
  static final Random _random = Random.secure();
  static final RegExp _roomCodePattern = RegExp(r'^\d{4}$');
  static final RegExp _whitespacePattern = RegExp(r'\s+');

  /// Minimum and maximum allowed match lengths in seconds.
  static const int minDurationSeconds = 1;
  static const int maxDurationSeconds = 60;

  /// Minimum and maximum accepted shake intensity per event.
  static const int minIntensity = 1;
  static const int maxIntensity = 5;

  /// Maximum allowed nickname length after trimming.
  static const int maxNicknameLength = 20;

  static String _channelFor(String roomCode) => 'shakesync-room-$roomCode';

  /// Cancels an active in-memory countdown timer for [roomCode].
  @doNotGenerate
  static void cancelTimer(String roomCode) {
    _MatchTimerManager.cancel(roomCode);
  }

  /// Cancels all active in-memory countdown timers.
  @doNotGenerate
  static void cancelAllTimers() {
    _MatchTimerManager.cancelAll();
  }

  /// Creates a new waiting room with a unique 4-digit join code and adds the
  /// creator as the host player.
  Future<MatchEvent> createRoom(
    Session session,
    String nickname, {
    int durationSeconds = 20,
  }) async {
    final cleanNickname = _validateNickname(nickname);
    final cleanDuration = durationSeconds.clamp(
      minDurationSeconds,
      maxDurationSeconds,
    );

    final event = await session.db.transaction((tx) async {
      final now = DateTime.now().toUtc();
      GameRoom? createdRoom;

      for (var attempt = 0; attempt < 30; attempt++) {
        final candidate = (1000 + _random.nextInt(9000)).toString();
        final existing = await GameRoom.db.findFirstRow(
          session,
          where: (t) => t.code.equals(candidate),
          transaction: tx,
        );
        if (existing != null) continue;

        createdRoom = await GameRoom.db.insertRow(
          session,
          GameRoom(
            code: candidate,
            status: RoomStatus.waiting,
            hostNickname: cleanNickname,
            durationSeconds: cleanDuration,
            createdAt: now,
          ),
          transaction: tx,
        );
        break;
      }

      if (createdRoom == null) {
        throw ShakeSyncException(
          code: 'code_exhausted',
          message: 'Could not allocate a unique room code. Please try again.',
        );
      }

      final host = await RoomPlayer.db.insertRow(
        session,
        RoomPlayer(
          roomCode: createdRoom.code,
          nickname: cleanNickname,
          score: 0,
          isHost: true,
          joinedAt: now,
        ),
        transaction: tx,
      );

      return MatchEvent(
        roomCode: createdRoom.code,
        status: createdRoom.status,
        remainingSeconds: createdRoom.durationSeconds,
        players: [host],
      );
    });

    await _broadcastEvent(session, event);
    return event;
  }

  /// Joins an existing waiting room by its 4-digit code.
  Future<MatchEvent> joinRoom(
    Session session,
    String roomCode,
    String nickname,
  ) async {
    final code = _validateRoomCode(roomCode);
    final cleanNickname = _validateNickname(nickname);

    final event = await session.db.transaction((tx) async {
      final room = await GameRoom.db.findFirstRow(
        session,
        where: (t) => t.code.equals(code),
        lockMode: LockMode.forUpdate,
        transaction: tx,
      );

      if (room == null) {
        throw ShakeSyncException(
          code: 'room_not_found',
          message: 'Room $code was not found. Double-check the 4-digit code.',
        );
      }

      if (room.status == RoomStatus.ended) {
        throw ShakeSyncException(
          code: 'match_ended',
          message: 'Room $code has already finished its match.',
        );
      }

      if (room.status == RoomStatus.live) {
        throw ShakeSyncException(
          code: 'match_live',
          message: 'Room $code is already live. Create a new room to play.',
        );
      }

      final existingPlayers = await RoomPlayer.db.find(
        session,
        where: (t) => t.roomCode.equals(code),
        transaction: tx,
      );

      final normalizedInput = cleanNickname.toLowerCase();
      final duplicateExists = existingPlayers.any(
        (player) => player.nickname.toLowerCase() == normalizedInput,
      );
      if (duplicateExists) {
        throw ShakeSyncException(
          code: 'nickname_taken',
          message:
              'Nickname "$cleanNickname" is already taken in room $code. Choose a different name.',
        );
      }

      try {
        await RoomPlayer.db.insertRow(
          session,
          RoomPlayer(
            roomCode: code,
            nickname: cleanNickname,
            score: 0,
            isHost: false,
            joinedAt: DateTime.now().toUtc(),
          ),
          transaction: tx,
        );
      } on DatabaseQueryException catch (e) {
        if (e.code == '23505') {
          throw ShakeSyncException(
            code: 'nickname_taken',
            message:
                'Nickname "$cleanNickname" is already taken in room $code. Choose a different name.',
          );
        }
        rethrow;
      }

      return _buildMatchEvent(session, room, transaction: tx);
    });

    await _broadcastEvent(session, event);
    return event;
  }

  /// Starts a waiting room and launches the server-authoritative countdown.
  Future<MatchEvent> startMatch(Session session, String roomCode) async {
    final code = _validateRoomCode(roomCode);
    DateTime? startedAtForTimer;
    var durationForTimer = 20;
    var shouldStartTimer = false;

    final event = await session.db.transaction((tx) async {
      final room = await GameRoom.db.findFirstRow(
        session,
        where: (t) => t.code.equals(code),
        lockMode: LockMode.forUpdate,
        transaction: tx,
      );

      if (room == null) {
        throw ShakeSyncException(
          code: 'room_not_found',
          message: 'Room $code was not found.',
        );
      }

      if (room.status == RoomStatus.ended) {
        throw ShakeSyncException(
          code: 'match_ended',
          message: 'Room $code has already ended.',
        );
      }

      if (room.status == RoomStatus.live) {
        startedAtForTimer = room.startedAt ?? DateTime.now().toUtc();
        durationForTimer = room.durationSeconds;
        return _buildMatchEvent(session, room, transaction: tx);
      }

      final players = await _loadSortedPlayers(session, code, transaction: tx);
      if (players.isEmpty) {
        throw ShakeSyncException(
          code: 'no_players',
          message: 'At least one player must join before starting.',
        );
      }

      final now = DateTime.now().toUtc();
      final liveRoom = await GameRoom.db.updateRow(
        session,
        room.copyWith(
          status: RoomStatus.live,
          startedAt: now,
        ),
        transaction: tx,
      );

      startedAtForTimer = now;
      durationForTimer = liveRoom.durationSeconds;
      shouldStartTimer = true;

      return MatchEvent(
        roomCode: liveRoom.code,
        status: liveRoom.status,
        remainingSeconds: liveRoom.durationSeconds,
        players: players,
      );
    });

    if (shouldStartTimer && startedAtForTimer != null) {
      await _broadcastEvent(session, event);
      _MatchTimerManager.start(
        serverpod: session.serverpod,
        roomCode: code,
        durationSeconds: durationForTimer,
        startedAt: startedAtForTimer!,
      );
    } else if (event.status == RoomStatus.live && startedAtForTimer != null) {
      _MatchTimerManager.ensureRunning(
        serverpod: session.serverpod,
        roomCode: code,
        durationSeconds: durationForTimer,
        startedAt: startedAtForTimer!,
      );
    }

    return event;
  }

  /// Atomically increments [nickname]'s score while the match in [roomCode] is
  /// live. Clamps [intensity] to 1..5 to prevent client-side score inflation.
  Future<MatchEvent> registerShake(
    Session session,
    String roomCode,
    String nickname,
    int intensity,
  ) async {
    final code = _validateRoomCode(roomCode);
    final cleanNickname = _validateNickname(nickname);
    final delta = intensity.clamp(minIntensity, maxIntensity);
    final nowUtc = DateTime.now().toUtc();

    final updateResult = await session.db.unsafeQuery(
      '''
UPDATE "room_player" AS p
SET "score" = p."score" + @delta
FROM "game_room" AS r
WHERE r."code" = p."roomCode"
  AND r."code" = @roomCode
  AND r."status" = 'live'
  AND LOWER(p."nickname") = LOWER(@nickname)
  AND (
    r."startedAt" IS NULL
    OR @nowUtc < r."startedAt" + (r."durationSeconds" * interval '1 second')
  )
RETURNING p."id"
''',
      parameters: QueryParameters.named({
        'delta': delta,
        'roomCode': code,
        'nickname': cleanNickname,
        'nowUtc': nowUtc,
      }),
    );

    if (updateResult.isEmpty) {
      final room = await GameRoom.db.findFirstRow(
        session,
        where: (t) => t.code.equals(code),
      );
      if (room == null) {
        throw ShakeSyncException(
          code: 'room_not_found',
          message: 'Room $code was not found.',
        );
      }
      if (room.status == RoomStatus.live &&
          _remainingSecondsFor(room, nowUtc) <= 0) {
        final finalized = await _finalizeRoom(session, code);
        if (finalized != null) {
          await _broadcastEvent(session, finalized);
        }
        throw ShakeSyncException(
          code: 'match_ended',
          message: 'Time is up in room $code.',
        );
      }
      if (room.status != RoomStatus.live) {
        throw ShakeSyncException(
          code: 'match_not_live',
          message: 'Shakes only count while the match is live.',
        );
      }
      throw ShakeSyncException(
        code: 'player_not_found',
        message: 'Player "$cleanNickname" is not in room $code.',
      );
    }

    final room = await GameRoom.db.findFirstRow(
      session,
      where: (t) => t.code.equals(code),
    );
    if (room == null) {
      throw ShakeSyncException(
        code: 'room_not_found',
        message: 'Room $code was not found.',
      );
    }

    final event = await _buildMatchEvent(session, room, nowUtc: nowUtc);
    await _broadcastEvent(session, event);
    return event;
  }

  /// Streams real-time [MatchEvent] snapshots for [roomCode] until the client
  /// disconnects or the match ends.
  Stream<MatchEvent> watchRoom(Session session, String roomCode) async* {
    final code = _validateRoomCode(roomCode);
    final channel = _channelFor(code);

    // Subscribe before reading the initial snapshot so updates fired during
    // subscription setup are never missed.
    final updateStream = session.messages.createStream<MatchEvent>(channel);
    var closed = false;
    session.addWillCloseListener((_) async {
      closed = true;
    });

    try {
      var room = await GameRoom.db.findFirstRow(
        session,
        where: (t) => t.code.equals(code),
      );
      if (room == null) {
        throw ShakeSyncException(
          code: 'room_not_found',
          message: 'Room $code was not found.',
        );
      }

      MatchEvent initialEvent;
      if (room.status == RoomStatus.live) {
        final remaining = _remainingSecondsFor(room, DateTime.now().toUtc());
        if (remaining <= 0) {
          final finalized = await _finalizeRoom(session, code);
          if (finalized != null) {
            await _broadcastEvent(session, finalized);
            initialEvent = finalized;
          } else {
            room = await GameRoom.db.findFirstRow(
              session,
              where: (t) => t.code.equals(code),
            );
            initialEvent = await _buildMatchEvent(session, room!);
          }
        } else {
          if (room.startedAt != null) {
            _MatchTimerManager.ensureRunning(
              serverpod: session.serverpod,
              roomCode: code,
              durationSeconds: room.durationSeconds,
              startedAt: room.startedAt!,
            );
          }
          initialEvent = await _buildMatchEvent(session, room);
        }
      } else {
        initialEvent = await _buildMatchEvent(session, room);
      }

      yield initialEvent;
      if (initialEvent.status == RoomStatus.ended || closed) {
        return;
      }

      await for (final event in updateStream) {
        if (closed) break;
        yield event;
        if (event.status == RoomStatus.ended) {
          break;
        }
      }
    } finally {
      closed = true;
    }
  }

  /// Returns persistent completed matches ordered by highest winning score,
  /// then most recently ended.
  Future<List<GameRoom>> getLeaderboard(
    Session session, {
    int limit = 15,
  }) async {
    final safeLimit = limit.clamp(1, 50);
    return GameRoom.db.find(
      session,
      where: (t) =>
          t.status.equals(RoomStatus.ended) & t.winnerScore.notEquals(null),
      orderByList: (t) => [
        t.winnerScore.desc(),
        t.endedAt.desc(),
        t.id.desc(),
      ],
      limit: safeLimit,
    );
  }

  static String _validateNickname(String raw) {
    final cleaned = raw.trim().replaceAll(_whitespacePattern, ' ');
    if (cleaned.isEmpty) {
      throw ShakeSyncException(
        code: 'invalid_nickname',
        message: 'Enter a nickname to join the match.',
      );
    }
    if (cleaned.length > maxNicknameLength) {
      throw ShakeSyncException(
        code: 'invalid_nickname',
        message: 'Nickname must be $maxNicknameLength characters or fewer.',
      );
    }
    return cleaned;
  }

  static String _validateRoomCode(String raw) {
    final cleaned = raw.trim();
    if (!_roomCodePattern.hasMatch(cleaned)) {
      throw ShakeSyncException(
        code: 'invalid_room_code',
        message: 'Enter a valid 4-digit room code.',
      );
    }
    return cleaned;
  }

  static int _remainingSecondsFor(GameRoom room, DateTime nowUtc) {
    if (room.status == RoomStatus.ended) return 0;
    if (room.status == RoomStatus.waiting) return room.durationSeconds;
    final startedAt = room.startedAt;
    if (startedAt == null) return room.durationSeconds;
    final elapsedMs = nowUtc.difference(startedAt.toUtc()).inMilliseconds;
    if (elapsedMs <= 0) return room.durationSeconds;
    final remainingMs = (room.durationSeconds * 1000) - elapsedMs;
    if (remainingMs <= 0) return 0;
    return (remainingMs / 1000).ceil().clamp(0, room.durationSeconds);
  }

  static Future<List<RoomPlayer>> _loadSortedPlayers(
    Session session,
    String roomCode, {
    Transaction? transaction,
  }) {
    return RoomPlayer.db.find(
      session,
      where: (t) => t.roomCode.equals(roomCode),
      orderByList: (t) => [
        t.score.desc(),
        t.joinedAt.asc(),
        t.id.asc(),
      ],
      transaction: transaction,
    );
  }

  static Future<MatchEvent> _buildMatchEvent(
    Session session,
    GameRoom room, {
    DateTime? nowUtc,
    Transaction? transaction,
  }) async {
    final players = await _loadSortedPlayers(
      session,
      room.code,
      transaction: transaction,
    );
    return MatchEvent(
      roomCode: room.code,
      status: room.status,
      remainingSeconds: _remainingSecondsFor(
        room,
        nowUtc ?? DateTime.now().toUtc(),
      ),
      players: players,
      winnerNickname: room.winnerNickname,
      winnerScore: room.winnerScore,
    );
  }

  static Future<void> _broadcastEvent(
    Session session,
    MatchEvent event,
  ) async {
    await session.messages.postMessage(
      _channelFor(event.roomCode),
      event,
    );
  }

  /// Finalizes a live room atomically, persisting winner/tie metadata and
  /// canceling any active timer for the room. Returns null if the room was
  /// already finalized or does not exist.
  static Future<MatchEvent?> _finalizeRoom(
    Session session,
    String roomCode,
  ) async {
    _MatchTimerManager.cancel(roomCode);

    return session.db.transaction((tx) async {
      final room = await GameRoom.db.findFirstRow(
        session,
        where: (t) => t.code.equals(roomCode),
        lockMode: LockMode.forUpdate,
        transaction: tx,
      );
      if (room == null || room.status != RoomStatus.live) {
        return null;
      }

      final players = await _loadSortedPlayers(
        session,
        roomCode,
        transaction: tx,
      );

      String? winnerNickname;
      int? winnerScore;
      if (players.isNotEmpty) {
        winnerScore = players.first.score;
        final tiedLeaders = players
            .where((player) => player.score == winnerScore)
            .toList();
        if (tiedLeaders.length > 1) {
          winnerNickname =
              'Tie: ${tiedLeaders.map((p) => p.nickname).join(' & ')}';
        } else {
          winnerNickname = tiedLeaders.first.nickname;
        }
      }

      final endedRoom = await GameRoom.db.updateRow(
        session,
        room.copyWith(
          status: RoomStatus.ended,
          endedAt: DateTime.now().toUtc(),
          winnerNickname: winnerNickname,
          winnerScore: winnerScore,
        ),
        transaction: tx,
      );

      return MatchEvent(
        roomCode: endedRoom.code,
        status: endedRoom.status,
        remainingSeconds: 0,
        players: players,
        winnerNickname: endedRoom.winnerNickname,
        winnerScore: endedRoom.winnerScore,
      );
    });
  }
}

class _ActiveMatchTimer {
  final int token;
  final Timer timer;
  bool inFlight = false;

  _ActiveMatchTimer({required this.token, required this.timer});
}

/// Manages one server-authoritative periodic countdown timer per live room.
class _MatchTimerManager {
  static final Map<String, _ActiveMatchTimer> _timers = {};
  static int _nextToken = 0;

  static void ensureRunning({
    required Serverpod serverpod,
    required String roomCode,
    required int durationSeconds,
    required DateTime startedAt,
  }) {
    if (_timers.containsKey(roomCode)) return;
    start(
      serverpod: serverpod,
      roomCode: roomCode,
      durationSeconds: durationSeconds,
      startedAt: startedAt,
    );
  }

  static void start({
    required Serverpod serverpod,
    required String roomCode,
    required int durationSeconds,
    required DateTime startedAt,
  }) {
    cancel(roomCode);
    final token = ++_nextToken;

    late final _ActiveMatchTimer entry;
    final timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (entry.inFlight) return;
      if (_timers[roomCode]?.token != token) {
        entry.timer.cancel();
        return;
      }

      entry.inFlight = true;
      unawaited(
        _runTick(
          serverpod: serverpod,
          roomCode: roomCode,
          durationSeconds: durationSeconds,
          startedAt: startedAt,
          token: token,
        ).whenComplete(() {
          entry.inFlight = false;
        }),
      );
    });

    entry = _ActiveMatchTimer(token: token, timer: timer);
    _timers[roomCode] = entry;
  }

  static Future<void> _runTick({
    required Serverpod serverpod,
    required String roomCode,
    required int durationSeconds,
    required DateTime startedAt,
    required int token,
  }) async {
    try {
      await serverpod.withSession((session) async {
        if (_timers[roomCode]?.token != token) return;

        final nowUtc = DateTime.now().toUtc();
        final elapsedMs = nowUtc.difference(startedAt.toUtc()).inMilliseconds;
        final remainingMs = (durationSeconds * 1000) - elapsedMs;

        if (remainingMs <= 0) {
          final finalized = await ShakeSyncEndpoint._finalizeRoom(
            session,
            roomCode,
          );
          if (finalized != null) {
            await ShakeSyncEndpoint._broadcastEvent(session, finalized);
          }
          return;
        }

        final room = await GameRoom.db.findFirstRow(
          session,
          where: (t) => t.code.equals(roomCode),
        );
        if (room == null || room.status != RoomStatus.live) {
          cancel(roomCode);
          return;
        }

        final event = await ShakeSyncEndpoint._buildMatchEvent(
          session,
          room,
          nowUtc: nowUtc,
        );
        await ShakeSyncEndpoint._broadcastEvent(session, event);
      });
    } catch (error, stackTrace) {
      // Log and stop only if the room cannot be recovered cleanly.
      try {
        await serverpod.withSession((session) async {
          session.log(
            'ShakeSync timer tick failed for room $roomCode: $error',
            level: LogLevel.error,
            exception: error,
            stackTrace: stackTrace,
          );
        });
      } catch (_) {
        cancel(roomCode);
      }
    }
  }

  static void cancel(String roomCode) {
    final existing = _timers.remove(roomCode);
    existing?.timer.cancel();
  }

  static void cancelAll() {
    final entries = List<_ActiveMatchTimer>.from(_timers.values);
    _timers.clear();
    for (final entry in entries) {
      entry.timer.cancel();
    }
  }
}
