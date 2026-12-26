/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'package:shakesync_client/src/protocol/protocol.dart' as _i9txto2n;
import 'room_player.dart' as _itqhi353;

/// Real-time room state snapshot broadcast to connected clients.
abstract class MatchEvent
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MatchEvent._({
    required this.roomCode,
    required this.status,
    required this.remainingSeconds,
    required this.players,
    this.winnerNickname,
    this.winnerScore,
  });

  factory MatchEvent({
    required String roomCode,
    required String status,
    required int remainingSeconds,
    required List<_itqhi353.RoomPlayer> players,
    String? winnerNickname,
    int? winnerScore,
  }) = _MatchEventImpl;

  factory MatchEvent.fromJson(Map<String, dynamic> jsonSerialization) {
    return MatchEvent(
      roomCode: jsonSerialization['roomCode'] as String,
      status: jsonSerialization['status'] as String,
      remainingSeconds: jsonSerialization['remainingSeconds'] as int,
      players: _i9txto2n.Protocol().deserialize<List<_itqhi353.RoomPlayer>>(
        jsonSerialization['players'],
      ),
      winnerNickname: jsonSerialization['winnerNickname'] as String?,
      winnerScore: jsonSerialization['winnerScore'] as int?,
    );
  }

  /// The 4-digit room code this event describes.
  String roomCode;

  /// Current room status: waiting, live, or ended.
  String status;

  /// Server-authoritative seconds remaining in the match.
  int remainingSeconds;

  /// Current player standings sorted by score descending.
  List<_itqhi353.RoomPlayer> players;

  /// Winning player nickname (or tie summary) once the match ends.
  String? winnerNickname;

  /// Winning score once the match ends.
  int? winnerScore;

  /// Returns a shallow copy of this [MatchEvent]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MatchEvent copyWith({
    String? roomCode,
    String? status,
    int? remainingSeconds,
    List<_itqhi353.RoomPlayer>? players,
    String? winnerNickname,
    int? winnerScore,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MatchEvent',
      'roomCode': roomCode,
      'status': status,
      'remainingSeconds': remainingSeconds,
      'players': players.toJson(valueToJson: (v) => v.toJson()),
      if (winnerNickname != null) 'winnerNickname': winnerNickname,
      if (winnerScore != null) 'winnerScore': winnerScore,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MatchEvent',
      'roomCode': roomCode,
      'status': status,
      'remainingSeconds': remainingSeconds,
      'players': players.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (winnerNickname != null) 'winnerNickname': winnerNickname,
      if (winnerScore != null) 'winnerScore': winnerScore,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MatchEventImpl extends MatchEvent {
  _MatchEventImpl({
    required String roomCode,
    required String status,
    required int remainingSeconds,
    required List<_itqhi353.RoomPlayer> players,
    String? winnerNickname,
    int? winnerScore,
  }) : super._(
         roomCode: roomCode,
         status: status,
         remainingSeconds: remainingSeconds,
         players: players,
         winnerNickname: winnerNickname,
         winnerScore: winnerScore,
       );

  /// Returns a shallow copy of this [MatchEvent]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MatchEvent copyWith({
    String? roomCode,
    String? status,
    int? remainingSeconds,
    List<_itqhi353.RoomPlayer>? players,
    Object? winnerNickname = _Undefined,
    Object? winnerScore = _Undefined,
  }) {
    return MatchEvent(
      roomCode: roomCode ?? this.roomCode,
      status: status ?? this.status,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      players: players ?? this.players.map((e0) => e0.copyWith()).toList(),
      winnerNickname: winnerNickname is String?
          ? winnerNickname
          : this.winnerNickname,
      winnerScore: winnerScore is int? ? winnerScore : this.winnerScore,
    );
  }
}
