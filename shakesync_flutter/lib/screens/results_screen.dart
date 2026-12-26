// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../state/game_controller.dart';
import '../theme/shakesync_theme.dart';
import '../widgets/hud_widgets.dart';

/// Post-match winner/tie celebration screen with final rankings and rematch.
class ResultsScreen extends StatelessWidget {
  const ResultsScreen({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final event = controller.currentEvent;
    if (event == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final players = event.players;
    final topScore = players.isEmpty ? 0 : players.first.score;
    final tiedLeaders = players.where((p) => p.score == topScore).toList();
    final isTie = tiedLeaders.length > 1;
    final maxScore = topScore <= 0 ? 1 : topScore;
    final lowerMe = controller.nickname.toLowerCase();

    final headline = players.isEmpty
        ? 'MATCH COMPLETE'
        : isTie
        ? 'DRAW AT $topScore PTS'
        : '${players.first.nickname.toUpperCase()} WINS';

    final subtitle = players.isEmpty
        ? 'No scores were recorded in room ${event.roomCode}.'
        : isTie
        ? '${tiedLeaders.map((p) => p.nickname).join(' and ')} tied for first place in room ${event.roomCode}.'
        : 'Room ${event.roomCode} finished with a winning score of $topScore points.';

    final accentColor = isTie ? ShakeSyncColors.coral : ShakeSyncColors.cyan;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ArenaPanel(
                    cornerTicks: true,
                    tickColor: accentColor,
                    borderColor: accentColor.withValues(alpha: 0.65),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 28,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          isTie
                              ? Icons.handshake_rounded
                              : Icons.emoji_events_rounded,
                          size: 46,
                          color: accentColor,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          isTie ? 'TIE MATCH' : 'FINAL RESULT',
                          style: ShakeSyncTheme.body(
                            size: 12,
                            weight: FontWeight.w700,
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          headline,
                          textAlign: TextAlign.center,
                          style: ShakeSyncTheme.display(
                            size: 32,
                            color: ShakeSyncColors.textPrimary,
                            tabular: true,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          subtitle,
                          textAlign: TextAlign.center,
                          style: ShakeSyncTheme.body(
                            size: 14,
                            color: ShakeSyncColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (controller.errorMessage != null) ...[
                    ErrorBanner(
                      message: controller.errorMessage!,
                      onDismiss: controller.clearError,
                    ),
                    const SizedBox(height: 16),
                  ],
                  ArenaPanel(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'FINAL RANKINGS',
                          style: ShakeSyncTheme.body(
                            size: 12,
                            weight: FontWeight.w700,
                            color: ShakeSyncColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        for (var i = 0; i < players.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          Builder(
                            builder: (context) {
                              final player = players[i];
                              final isMe =
                                  player.nickname.toLowerCase() == lowerMe;
                              final color = ShakeSyncColors.playerColorAt(i);
                              final ratio = (player.score / maxScore).clamp(
                                0.03,
                                1.0,
                              );
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      SizedBox(
                                        width: 30,
                                        child: Text(
                                          '#${i + 1}',
                                          style: ShakeSyncTheme.display(
                                            size: 16,
                                            color: player.score == topScore
                                                ? accentColor
                                                : ShakeSyncColors.textMuted,
                                            tabular: true,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          isMe
                                              ? '${player.nickname} (You)'
                                              : player.nickname,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: ShakeSyncTheme.body(
                                            size: 15,
                                            weight: isMe
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${player.score} pts',
                                        style: ShakeSyncTheme.display(
                                          size: 18,
                                          color: color,
                                          tabular: true,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: ShakeSyncColors.surfaceInset,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    alignment: Alignment.centerLeft,
                                    child: FractionallySizedBox(
                                      widthFactor: player.score == 0
                                          ? 0.02
                                          : ratio,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: color,
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: controller.isBusy
                        ? null
                        : controller.rematchAsNewRoom,
                    child: controller.isBusy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: ShakeSyncColors.cyanDeep,
                            ),
                          )
                        : const Text('REMATCH / NEW ROOM'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: controller.openLeaderboard,
                          icon: const Icon(Icons.leaderboard_rounded, size: 18),
                          label: const Text('Leaderboard'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: controller.leaveRoom,
                          child: const Text('Back Home'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
