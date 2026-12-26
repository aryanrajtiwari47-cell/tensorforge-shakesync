import 'package:shakesync_server/src/endpoints/shakesync_endpoint.dart';
import 'package:shakesync_server/src/generated/protocol.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given ShakeSyncEndpoint',
    (sessionBuilder, endpoints) {
      tearDown(() {
        ShakeSyncEndpoint.cancelAllTimers();
      });

      test(
        'when creating a room then returns waiting 4-digit room with host',
        () async {
          final event = await endpoints.shakeSync.createRoom(
            sessionBuilder,
            'Alex',
            durationSeconds: 15,
          );

          expect(RegExp(r'^\d{4}$').hasMatch(event.roomCode), isTrue);
          expect(event.status, 'waiting');
          expect(event.remainingSeconds, 15);
          expect(event.players, hasLength(1));
          expect(event.players.first.nickname, 'Alex');
          expect(event.players.first.isHost, isTrue);
          expect(event.players.first.score, 0);
        },
      );

      test(
        'when joining with duplicate nickname or invalid code then throws descriptive error',
        () async {
          final room = await endpoints.shakeSync.createRoom(
            sessionBuilder,
            'Alex',
            durationSeconds: 20,
          );

          await expectLater(
            endpoints.shakeSync.joinRoom(sessionBuilder, room.roomCode, 'alex'),
            throwsA(
              isA<ShakeSyncException>().having(
                (e) => e.code,
                'code',
                'nickname_taken',
              ),
            ),
          );

          await expectLater(
            endpoints.shakeSync.joinRoom(sessionBuilder, '12', 'Sam'),
            throwsA(
              isA<ShakeSyncException>().having(
                (e) => e.code,
                'code',
                'invalid_room_code',
              ),
            ),
          );

          await expectLater(
            endpoints.shakeSync.joinRoom(sessionBuilder, '0001', 'Sam'),
            throwsA(
              isA<ShakeSyncException>().having(
                (e) => e.code,
                'code',
                'room_not_found',
              ),
            ),
          );
        },
      );

      test('when shaking before match starts then rejects shake', () async {
        final room = await endpoints.shakeSync.createRoom(
          sessionBuilder,
          'Alex',
          durationSeconds: 20,
        );

        await expectLater(
          endpoints.shakeSync.registerShake(
            sessionBuilder,
            room.roomCode,
            'Alex',
            3,
          ),
          throwsA(
            isA<ShakeSyncException>().having(
              (e) => e.code,
              'code',
              'match_not_live',
            ),
          ),
        );
      });

      test(
        'when running a live match then clamps intensity, streams updates, and persists leaderboard winner',
        () async {
          final created = await endpoints.shakeSync.createRoom(
            sessionBuilder,
            'Alex',
            durationSeconds: 1,
          );
          final joined = await endpoints.shakeSync.joinRoom(
            sessionBuilder,
            created.roomCode,
            'Sam',
          );
          expect(joined.players, hasLength(2));

          final stream = endpoints.shakeSync.watchRoom(
            sessionBuilder,
            created.roomCode,
          );
          final received = <MatchEvent>[];
          final sub = stream.listen(received.add);
          await flushEventQueue();

          final started = await endpoints.shakeSync.startMatch(
            sessionBuilder,
            created.roomCode,
          );
          expect(started.status, 'live');

          // Exceeds max intensity 5 -> clamped to 5.
          final shake1 = await endpoints.shakeSync.registerShake(
            sessionBuilder,
            created.roomCode,
            'Alex',
            99,
          );
          expect(
            shake1.players.firstWhere((p) => p.nickname == 'Alex').score,
            5,
          );

          // Below min intensity 1 -> clamped to 1.
          final shake2 = await endpoints.shakeSync.registerShake(
            sessionBuilder,
            created.roomCode,
            'Sam',
            -4,
          );
          expect(
            shake2.players.firstWhere((p) => p.nickname == 'Sam').score,
            1,
          );

          // Wait for the server-authoritative countdown to finish.
          await Future<void>.delayed(const Duration(milliseconds: 2200));
          await sub.cancel();

          expect(received.any((e) => e.status == 'waiting'), isTrue);
          expect(received.any((e) => e.status == 'live'), isTrue);
          final endedEvent = received.lastWhere((e) => e.status == 'ended');
          expect(endedEvent.winnerNickname, 'Alex');
          expect(endedEvent.winnerScore, 5);

          final leaderboard = await endpoints.shakeSync.getLeaderboard(
            sessionBuilder,
            limit: 15,
          );
          expect(leaderboard, isNotEmpty);
          expect(leaderboard.first.code, created.roomCode);
          expect(leaderboard.first.winnerNickname, 'Alex');
          expect(leaderboard.first.winnerScore, 5);

          await expectLater(
            endpoints.shakeSync.joinRoom(
              sessionBuilder,
              created.roomCode,
              'Jordan',
            ),
            throwsA(
              isA<ShakeSyncException>().having(
                (e) => e.code,
                'code',
                'match_ended',
              ),
            ),
          );
        },
      );
      test(
        'when top players tie then persists tie summary cleanly',
        () async {
          final created = await endpoints.shakeSync.createRoom(
            sessionBuilder,
            'Alex',
            durationSeconds: 1,
          );
          await endpoints.shakeSync.joinRoom(
            sessionBuilder,
            created.roomCode,
            'Sam',
          );

          final stream = endpoints.shakeSync.watchRoom(
            sessionBuilder,
            created.roomCode,
          );
          final received = <MatchEvent>[];
          final sub = stream.listen(received.add);
          await flushEventQueue();

          await endpoints.shakeSync.startMatch(
            sessionBuilder,
            created.roomCode,
          );
          await endpoints.shakeSync.registerShake(
            sessionBuilder,
            created.roomCode,
            'Alex',
            3,
          );
          await endpoints.shakeSync.registerShake(
            sessionBuilder,
            created.roomCode,
            'Sam',
            3,
          );

          await Future<void>.delayed(const Duration(milliseconds: 2200));
          await sub.cancel();

          final endedEvent = received.lastWhere((e) => e.status == 'ended');
          expect(endedEvent.winnerNickname, 'Tie: Alex & Sam');
          expect(endedEvent.winnerScore, 3);
        },
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
  );
}
