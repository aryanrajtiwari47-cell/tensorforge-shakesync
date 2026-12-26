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

/// A ShakeSync game room stored in PostgreSQL.
abstract class GameRoom
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  GameRoom._({
    this.id,
    required this.code,
    String? status,
    required this.hostNickname,
    int? durationSeconds,
    this.startedAt,
    this.endedAt,
    this.winnerNickname,
    this.winnerScore,
    DateTime? createdAt,
  }) : status = status ?? 'waiting',
       durationSeconds = durationSeconds ?? 20,
       createdAt = createdAt ?? DateTime.now();

  factory GameRoom({
    int? id,
    required String code,
    String? status,
    required String hostNickname,
    int? durationSeconds,
    DateTime? startedAt,
    DateTime? endedAt,
    String? winnerNickname,
    int? winnerScore,
    DateTime? createdAt,
  }) = _GameRoomImpl;

  factory GameRoom.fromJson(Map<String, dynamic> jsonSerialization) {
    return GameRoom(
      id: jsonSerialization['id'] as int?,
      code: jsonSerialization['code'] as String,
      status: jsonSerialization['status'] as String?,
      hostNickname: jsonSerialization['hostNickname'] as String,
      durationSeconds: jsonSerialization['durationSeconds'] as int?,
      startedAt: jsonSerialization['startedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['startedAt']),
      endedAt: jsonSerialization['endedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['endedAt']),
      winnerNickname: jsonSerialization['winnerNickname'] as String?,
      winnerScore: jsonSerialization['winnerScore'] as int?,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  /// Unique 4-digit join code for the room.
  String code;

  /// Current match lifecycle status: waiting, live, or ended.
  String status;

  /// Nickname of the player who created the room.
  String hostNickname;

  /// Match duration in seconds.
  int durationSeconds;

  /// UTC timestamp when the match started.
  DateTime? startedAt;

  /// UTC timestamp when the match ended.
  DateTime? endedAt;

  /// Winning player nickname (or tie summary) after match ends.
  String? winnerNickname;

  /// Highest score recorded when the match ended.
  int? winnerScore;

  /// UTC timestamp when the room was created.
  DateTime createdAt;

  /// Returns a shallow copy of this [GameRoom]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  GameRoom copyWith({
    int? id,
    String? code,
    String? status,
    String? hostNickname,
    int? durationSeconds,
    DateTime? startedAt = const _isc.$UndefinedDateTime(),
    DateTime? endedAt = const _isc.$UndefinedDateTime(),
    String? winnerNickname,
    int? winnerScore,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'GameRoom',
      if (id != null) 'id': id,
      'code': code,
      'status': status,
      'hostNickname': hostNickname,
      'durationSeconds': durationSeconds,
      if (startedAt != null) 'startedAt': startedAt?.toJson(),
      if (endedAt != null) 'endedAt': endedAt?.toJson(),
      if (winnerNickname != null) 'winnerNickname': winnerNickname,
      if (winnerScore != null) 'winnerScore': winnerScore,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'GameRoom',
      if (id != null) 'id': id,
      'code': code,
      'status': status,
      'hostNickname': hostNickname,
      'durationSeconds': durationSeconds,
      if (startedAt != null) 'startedAt': startedAt?.toJson(),
      if (endedAt != null) 'endedAt': endedAt?.toJson(),
      if (winnerNickname != null) 'winnerNickname': winnerNickname,
      if (winnerScore != null) 'winnerScore': winnerScore,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _GameRoomImpl extends GameRoom {
  _GameRoomImpl({
    int? id,
    required String code,
    String? status,
    required String hostNickname,
    int? durationSeconds,
    DateTime? startedAt,
    DateTime? endedAt,
    String? winnerNickname,
    int? winnerScore,
    DateTime? createdAt,
  }) : super._(
         id: id,
         code: code,
         status: status,
         hostNickname: hostNickname,
         durationSeconds: durationSeconds,
         startedAt: startedAt,
         endedAt: endedAt,
         winnerNickname: winnerNickname,
         winnerScore: winnerScore,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [GameRoom]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  GameRoom copyWith({
    Object? id = _Undefined,
    String? code,
    String? status,
    String? hostNickname,
    int? durationSeconds,
    DateTime? startedAt = const _isc.$UndefinedDateTime(),
    DateTime? endedAt = const _isc.$UndefinedDateTime(),
    Object? winnerNickname = _Undefined,
    Object? winnerScore = _Undefined,
    DateTime? createdAt,
  }) {
    return GameRoom(
      id: id is int? ? id : this.id,
      code: code ?? this.code,
      status: status ?? this.status,
      hostNickname: hostNickname ?? this.hostNickname,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      startedAt: startedAt is _isc.UndefinedSentinel
          ? this.startedAt
          : startedAt,
      endedAt: endedAt is _isc.UndefinedSentinel ? this.endedAt : endedAt,
      winnerNickname: winnerNickname is String?
          ? winnerNickname
          : this.winnerNickname,
      winnerScore: winnerScore is int? ? winnerScore : this.winnerScore,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
