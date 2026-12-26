// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shakesync_client/shakesync_client.dart';

import '../state/game_controller.dart';
import '../theme/shakesync_theme.dart';
import '../widgets/hud_widgets.dart';

/// Persistent leaderboard showing completed matches queried from PostgreSQL.
class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 16, 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: controller.closeLeaderboard,
                        icon: const Icon(Icons.arrow_back_rounded),
                        tooltip: 'Back',
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'LEADERBOARD',
                        style: ShakeSyncTheme.display(
                          size: 22,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: controller.leaderboardLoading
                            ? null
                            : controller.loadLeaderboard,
                        icon: const Icon(Icons.refresh_rounded),
                        tooltip: 'Refresh leaderboard',
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Highest winning scores saved in PostgreSQL.',
                    style: ShakeSyncTheme.body(
                      size: 13.5,
                      color: ShakeSyncColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(child: _buildBody()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (controller.leaderboardLoading && controller.leaderboard.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: ShakeSyncColors.cyan),
            const SizedBox(height: 14),
            Text(
              'Loading match history...',
              style: ShakeSyncTheme.body(
                size: 14,
                color: ShakeSyncColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    if (controller.leaderboardError != null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ArenaPanel(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 36,
                  color: ShakeSyncColors.error,
                ),
                const SizedBox(height: 12),
                Text(
                  controller.leaderboardError!,
                  textAlign: TextAlign.center,
                  style: ShakeSyncTheme.body(size: 14),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: controller.loadLeaderboard,
                  child: const Text('RETRY'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (controller.leaderboard.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ArenaPanel(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.leaderboard_outlined,
                  size: 40,
                  color: ShakeSyncColors.textMuted,
                ),
                const SizedBox(height: 12),
                Text(
                  'No completed matches yet',
                  style: ShakeSyncTheme.display(size: 20),
                ),
                const SizedBox(height: 8),
                Text(
                  'Finish a ShakeSync match and the winning score will appear here automatically.',
                  textAlign: TextAlign.center,
                  style: ShakeSyncTheme.body(
                    size: 14,
                    color: ShakeSyncColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: controller.closeLeaderboard,
                  child: const Text('BACK TO ARENA'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: controller.loadLeaderboard,
      color: ShakeSyncColors.cyan,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: controller.leaderboard.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final room = controller.leaderboard[index];
          return _LeaderboardRow(rank: index + 1, room: room);
        },
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({required this.rank, required this.room});

  final int rank;
  final GameRoom room;

  @override
  Widget build(BuildContext context) {
    final isTop = rank == 1;
    final winner = room.winnerNickname ?? 'Unknown';
    final isTie = winner.startsWith('Tie: ');
    final rankColor = isTop
        ? ShakeSyncColors.cyan
        : rank == 2
        ? ShakeSyncColors.coral
        : ShakeSyncColors.textMuted;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: ShakeSyncColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isTop
              ? ShakeSyncColors.cyan.withValues(alpha: 0.65)
              : ShakeSyncColors.border,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '#$rank',
              style: ShakeSyncTheme.display(
                size: 18,
                color: rankColor,
                tabular: true,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  winner,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ShakeSyncTheme.body(
                    size: 15.5,
                    weight: FontWeight.w700,
                    color: isTie
                        ? ShakeSyncColors.coral
                        : ShakeSyncColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Room ${room.code} / ${room.durationSeconds}s / ${_formatAge(room.endedAt)}',
                  style: ShakeSyncTheme.body(
                    size: 12.5,
                    color: ShakeSyncColors.textSecondary,
                    tabular: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${room.winnerScore ?? 0}',
                style: ShakeSyncTheme.display(
                  size: 24,
                  color: rankColor == ShakeSyncColors.textMuted
                      ? ShakeSyncColors.textPrimary
                      : rankColor,
                  tabular: true,
                ),
              ),
              Text(
                'PTS',
                style: ShakeSyncTheme.body(
                  size: 10,
                  weight: FontWeight.w700,
                  color: ShakeSyncColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _formatAge(DateTime? endedAt) {
    if (endedAt == null) return 'finished';
    final diff = DateTime.now().toUtc().difference(endedAt.toUtc());
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}
