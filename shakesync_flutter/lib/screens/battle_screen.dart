import 'dart:async';

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shakesync_client/shakesync_client.dart';

import '../services/shake_detector.dart';
import '../state/game_controller.dart';
import '../theme/shakesync_theme.dart';
import '../widgets/hud_widgets.dart';

/// Live match arena with server-authoritative countdown ring, tug-of-war or
/// multi-player race bars, accelerometer sensing, and large tap/Space pad.
class BattleScreen extends StatefulWidget {
  const BattleScreen({super.key, required this.controller});

  final GameController controller;

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _manualShake() {
    unawaited(widget.controller.triggerShake(intensity: 2));
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final event = ctrl.currentEvent;
    if (event == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final players = event.players;
    final myScore = ctrl.currentPlayer?.score ?? 0;
    final sensorActive = ctrl.sensorAvailability == SensorAvailability.active;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): _manualShake,
      },
      child: Focus(
        focusNode: _focusNode,
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 780;
                return Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: isWide ? 32 : 18,
                      vertical: 16,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: isWide ? 940 : 480),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHeader(event.roomCode, ctrl),
                          const SizedBox(height: 16),
                          if (ctrl.errorMessage != null) ...[
                            ErrorBanner(
                              message: ctrl.errorMessage!,
                              onDismiss: ctrl.clearError,
                            ),
                            const SizedBox(height: 14),
                          ],
                          if (isWide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: _buildArenaPanel(
                                    remaining: event.remainingSeconds,
                                    total: ctrl.matchDurationSeconds,
                                    sensorActive: sensorActive,
                                    myScore: myScore,
                                    ctrl: ctrl,
                                  ),
                                ),
                                const SizedBox(width: 24),
                                Expanded(
                                  flex: 5,
                                  child: _buildStandingsPanel(
                                    players: players,
                                    currentNickname: ctrl.nickname,
                                    sensorAvailability: ctrl.sensorAvailability,
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            Center(
                              child: CountdownRing(
                                remainingSeconds: event.remainingSeconds,
                                totalSeconds: ctrl.matchDurationSeconds,
                                size: 118,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _buildComparisonCard(players, ctrl.nickname),
                            const SizedBox(height: 16),
                            ShakePadButton(
                              pulseToken: ctrl.shakePulseToken,
                              lastIntensity: ctrl.lastShakeIntensity,
                              onTap: _manualShake,
                              sensorActive: sensorActive,
                              playerScore: myScore,
                            ),
                            const SizedBox(height: 12),
                            _SensorStatusRow(
                              availability: ctrl.sensorAvailability,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String roomCode, GameController ctrl) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: ShakeSyncColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ShakeSyncColors.border),
          ),
          child: Text(
            'ROOM $roomCode',
            style: ShakeSyncTheme.display(
              size: 13,
              color: ShakeSyncColors.textPrimary,
              letterSpacing: 1.0,
              tabular: true,
            ),
          ),
        ),
        const SizedBox(width: 10),
        ConnectionChip(
          status: ctrl.connectionStatus,
          onRetry: ctrl.reconnectRoom,
        ),
        const Spacer(),
        TextButton(
          onPressed: ctrl.leaveRoom,
          child: const Text('Exit'),
        ),
      ],
    );
  }

  Widget _buildArenaPanel({
    required int remaining,
    required int total,
    required bool sensorActive,
    required int myScore,
    required GameController ctrl,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: CountdownRing(
            remainingSeconds: remaining,
            totalSeconds: total,
            size: 146,
          ),
        ),
        const SizedBox(height: 20),
        ShakePadButton(
          pulseToken: ctrl.shakePulseToken,
          lastIntensity: ctrl.lastShakeIntensity,
          onTap: _manualShake,
          sensorActive: sensorActive,
          playerScore: myScore,
        ),
      ],
    );
  }

  Widget _buildStandingsPanel({
    required List<RoomPlayer> players,
    required String currentNickname,
    required SensorAvailability sensorAvailability,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildComparisonCard(players, currentNickname),
        const SizedBox(height: 14),
        _SensorStatusRow(availability: sensorAvailability),
      ],
    );
  }

  Widget _buildComparisonCard(
    List<RoomPlayer> players,
    String currentNickname,
  ) {
    return ArenaPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            players.length == 2
                ? 'TUG OF WAR'
                : players.length == 1
                ? 'SOLO SPRINT'
                : 'LIVE RACE',
            style: ShakeSyncTheme.body(
              size: 12,
              weight: FontWeight.w700,
              color: ShakeSyncColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          if (players.length == 2)
            TugOfWarBar(
              leftPlayer: players[0],
              rightPlayer: players[1],
              currentNickname: currentNickname,
            )
          else if (players.isNotEmpty)
            PlayerRaceBars(
              players: players,
              currentNickname: currentNickname,
            )
          else
            Text(
              'Waiting for player scores.',
              style: ShakeSyncTheme.body(
                size: 14,
                color: ShakeSyncColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

class _SensorStatusRow extends StatelessWidget {
  const _SensorStatusRow({required this.availability});

  final SensorAvailability availability;

  @override
  Widget build(BuildContext context) {
    final isActive = availability == SensorAvailability.active;
    final label = isActive
        ? 'Accelerometer active: shake your device or tap the pad'
        : 'Tap mode active: tap the pad or press Space to score';
    final icon = isActive ? Icons.vibration_rounded : Icons.touch_app_rounded;
    final color = isActive
        ? ShakeSyncColors.live
        : ShakeSyncColors.textSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: ShakeSyncColors.surfaceInset,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ShakeSyncColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              style: ShakeSyncTheme.body(
                size: 12.5,
                color: ShakeSyncColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
