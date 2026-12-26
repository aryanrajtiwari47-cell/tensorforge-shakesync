// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shakesync_client/shakesync_client.dart';

import '../state/game_controller.dart';
import '../theme/shakesync_theme.dart';
import '../widgets/hud_widgets.dart';

/// Waiting lobby displaying the shareable 4-digit code, live connected player
/// roster, and host start trigger.
class LobbyScreen extends StatelessWidget {
  const LobbyScreen({super.key, required this.controller});

  final GameController controller;

  Future<void> _copyCode(BuildContext context, String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Copied room code $code to clipboard')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final event = controller.currentEvent;
    if (event == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final players = event.players;
    final hostName = players.isEmpty
        ? 'the host'
        : players
              .firstWhere((p) => p.isHost, orElse: () => players.first)
              .nickname;
    final canStart =
        controller.isHost && players.isNotEmpty && !controller.isBusy;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 760;
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isWide ? 32 : 20,
                  vertical: 20,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isWide ? 820 : 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: controller.leaveRoom,
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              size: 18,
                            ),
                            label: const Text('Leave'),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                            ),
                          ),
                          const Spacer(),
                          ConnectionChip(
                            status: controller.connectionStatus,
                            onRetry: controller.reconnectRoom,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (controller.errorMessage != null) ...[
                        ErrorBanner(
                          message: controller.errorMessage!,
                          onDismiss: controller.clearError,
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 5,
                              child: _buildRoomCodeCard(
                                context,
                                event.roomCode,
                                controller.matchDurationSeconds,
                              ),
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              flex: 5,
                              child: _buildRosterPanel(
                                event.roomCode,
                                players,
                              ),
                            ),
                          ],
                        )
                      else ...[
                        _buildRoomCodeCard(
                          context,
                          event.roomCode,
                          controller.matchDurationSeconds,
                        ),
                        const SizedBox(height: 16),
                        _buildRosterPanel(event.roomCode, players),
                      ],
                      const SizedBox(height: 22),
                      if (controller.isHost) ...[
                        ElevatedButton(
                          onPressed: canStart ? controller.startMatch : null,
                          child: controller.isBusy
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: ShakeSyncColors.cyanDeep,
                                  ),
                                )
                              : const Text('START MATCH'),
                        ),
                        if (players.length == 1) ...[
                          const SizedBox(height: 10),
                          Text(
                            'Solo test mode ready. You can start now or join with code ${event.roomCode} from a second device first.',
                            textAlign: TextAlign.center,
                            style: ShakeSyncTheme.body(
                              size: 13,
                              color: ShakeSyncColors.textSecondary,
                            ),
                          ),
                        ],
                      ] else
                        ArenaPanel(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 16,
                          ),
                          backgroundColor: ShakeSyncColors.surfaceInset,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: ShakeSyncColors.cyan,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Flexible(
                                child: Text(
                                  'Waiting for $hostName to start the match',
                                  style: ShakeSyncTheme.body(
                                    size: 14,
                                    color: ShakeSyncColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildRoomCodeCard(
    BuildContext context,
    String code,
    int durationSeconds,
  ) {
    return ArenaPanel(
      cornerTicks: true,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(
        children: [
          Text(
            'ROOM CODE',
            style: ShakeSyncTheme.body(
              size: 12,
              weight: FontWeight.w700,
              color: ShakeSyncColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          SelectableText(
            code,
            style: ShakeSyncTheme.display(
              size: 62,
              color: ShakeSyncColors.cyan,
              letterSpacing: 12,
              tabular: true,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '$durationSeconds-second sprint',
            style: ShakeSyncTheme.body(
              size: 13.5,
              color: ShakeSyncColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () => _copyCode(context, code),
            icon: const Icon(Icons.copy_rounded, size: 17),
            label: const Text('Copy code'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(156, 44),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRosterPanel(String roomCode, List<RoomPlayer> players) {
    final lowerMe = controller.nickname.toLowerCase();

    return ArenaPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'PLAYERS',
                style: ShakeSyncTheme.body(
                  size: 12,
                  weight: FontWeight.w700,
                  color: ShakeSyncColors.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: ShakeSyncColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${players.length}',
                  style: ShakeSyncTheme.display(
                    size: 12,
                    color: ShakeSyncColors.cyan,
                    tabular: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (players.isEmpty)
            Text(
              'No players connected yet. Share code $roomCode to invite others.',
              style: ShakeSyncTheme.body(
                size: 14,
                color: ShakeSyncColors.textSecondary,
              ),
            )
          else
            for (var i = 0; i < players.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              Builder(
                builder: (context) {
                  final player = players[i];
                  final isMe = player.nickname.toLowerCase() == lowerMe;
                  final accent = ShakeSyncColors.playerColorAt(i);
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: ShakeSyncColors.surfaceInset,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isMe
                            ? accent.withValues(alpha: 0.7)
                            : ShakeSyncColors.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            isMe ? '${player.nickname} (You)' : player.nickname,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ShakeSyncTheme.body(
                              size: 15,
                              weight: isMe ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                        if (player.isHost)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: ShakeSyncColors.cyan.withValues(
                                alpha: 0.14,
                              ),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: ShakeSyncColors.cyan.withValues(
                                  alpha: 0.45,
                                ),
                              ),
                            ),
                            child: Text(
                              'HOST',
                              style: ShakeSyncTheme.display(
                                size: 10.5,
                                color: ShakeSyncColors.cyan,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ],
        ],
      ),
    );
  }
}
