import 'dart:math' as math;

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shakesync_client/shakesync_client.dart';

import '../state/game_controller.dart';
import '../theme/shakesync_theme.dart';

/// Custom painted ShakeSync brand emblem: two synced opposing motion waves.
class ShakeSyncMark extends StatelessWidget {
  const ShakeSyncMark({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _ShakeSyncMarkPainter()),
    );
  }
}

class _ShakeSyncMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.width * 0.24),
    );
    canvas.drawRRect(
      bgRect,
      Paint()..color = ShakeSyncColors.surfaceElevated,
    );
    canvas.drawRRect(
      bgRect,
      Paint()
        ..color = ShakeSyncColors.borderStrong
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final w = size.width;
    final h = size.height;
    final cy = h * 0.5;

    final cyanWave = Path()
      ..moveTo(w * 0.16, cy)
      ..lineTo(w * 0.30, cy)
      ..lineTo(w * 0.39, cy - h * 0.22)
      ..lineTo(w * 0.48, cy + h * 0.14)
      ..lineTo(w * 0.55, cy);

    final coralWave = Path()
      ..moveTo(w * 0.45, cy)
      ..lineTo(w * 0.52, cy - h * 0.14)
      ..lineTo(w * 0.61, cy + h * 0.22)
      ..lineTo(w * 0.70, cy)
      ..lineTo(w * 0.84, cy);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.4, w * 0.068)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(cyanWave, stroke..color = ShakeSyncColors.cyan);
    canvas.drawPath(coralWave, stroke..color = ShakeSyncColors.coral);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Matte surface card with optional subtle corner ticks inspired by broadcast
/// scoreboards.
class ArenaPanel extends StatelessWidget {
  const ArenaPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderColor = ShakeSyncColors.border,
    this.backgroundColor = ShakeSyncColors.surface,
    this.cornerTicks = false,
    this.tickColor = ShakeSyncColors.cyan,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color borderColor;
  final Color backgroundColor;
  final bool cornerTicks;
  final Color tickColor;

  @override
  Widget build(BuildContext context) {
    final container = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: child,
    );

    if (!cornerTicks) return container;
    return CustomPaint(
      foregroundPainter: _CornerTicksPainter(color: tickColor),
      child: container,
    );
  }
}

class _CornerTicksPainter extends CustomPainter {
  _CornerTicksPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const len = 14.0;
    const inset = 0.75;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;

    // Top-left
    canvas.drawLine(
      const Offset(inset, len),
      const Offset(inset, inset),
      paint,
    );
    canvas.drawLine(
      const Offset(inset, inset),
      const Offset(len, inset),
      paint,
    );

    // Bottom-right
    canvas.drawLine(
      Offset(size.width - len, size.height - inset),
      Offset(size.width - inset, size.height - inset),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - inset, size.height - inset),
      Offset(size.width - inset, size.height - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CornerTicksPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Real-time stream status pill driven strictly by live socket state.
class ConnectionChip extends StatelessWidget {
  const ConnectionChip({
    super.key,
    required this.status,
    this.onRetry,
  });

  final ConnectionStatus status;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    late final Color dotColor;
    late final String label;
    switch (status) {
      case ConnectionStatus.connected:
        dotColor = ShakeSyncColors.live;
        label = 'Live';
      case ConnectionStatus.connecting:
        dotColor = ShakeSyncColors.cyan;
        label = 'Connecting';
      case ConnectionStatus.reconnecting:
        dotColor = ShakeSyncColors.warning;
        label = 'Reconnecting';
      case ConnectionStatus.disconnected:
        dotColor = ShakeSyncColors.error;
        label = 'Offline';
    }

    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: ShakeSyncColors.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ShakeSyncColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: ShakeSyncTheme.body(
              size: 12,
              weight: FontWeight.w600,
              color: ShakeSyncColors.textPrimary,
            ),
          ),
          if (status == ConnectionStatus.disconnected && onRetry != null) ...[
            const SizedBox(width: 6),
            Text(
              'Retry',
              style: ShakeSyncTheme.body(
                size: 12,
                weight: FontWeight.w700,
                color: ShakeSyncColors.cyan,
              ),
            ),
          ],
        ],
      ),
    );

    if (status == ConnectionStatus.disconnected && onRetry != null) {
      return Semantics(
        button: true,
        label: 'Reconnect to room stream',
        child: InkWell(
          onTap: onRetry,
          borderRadius: BorderRadius.circular(8),
          child: content,
        ),
      );
    }
    return content;
  }
}

/// Dismissible inline error banner with clear contrast.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({
    super.key,
    required this.message,
    required this.onDismiss,
  });

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: ShakeSyncColors.errorSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ShakeSyncColors.error.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: ShakeSyncColors.error,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: ShakeSyncTheme.body(
                size: 13.5,
                color: ShakeSyncColors.textPrimary,
              ),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close_rounded, size: 18),
            color: ShakeSyncColors.textSecondary,
            tooltip: 'Dismiss error',
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}

/// Sweeping countdown timer ring that turns coral-amber in the final 5 seconds.
class CountdownRing extends StatelessWidget {
  const CountdownRing({
    super.key,
    required this.remainingSeconds,
    required this.totalSeconds,
    this.size = 132,
  });

  final int remainingSeconds;
  final int totalSeconds;
  final double size;

  @override
  Widget build(BuildContext context) {
    final safeTotal = totalSeconds <= 0 ? 1 : totalSeconds;
    final targetProgress = (remainingSeconds / safeTotal).clamp(0.0, 1.0);
    final isUrgent = remainingSeconds <= 5 && remainingSeconds > 0;
    final ringColor = isUrgent ? ShakeSyncColors.coral : ShakeSyncColors.cyan;

    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: targetProgress),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) {
          return CustomPaint(
            painter: _CountdownRingPainter(
              progress: value,
              color: ringColor,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$remainingSeconds',
                    style: ShakeSyncTheme.display(
                      size: size * 0.36,
                      color: isUrgent
                          ? ShakeSyncColors.coral
                          : ShakeSyncColors.textPrimary,
                      tabular: true,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'SEC LEFT',
                    style: ShakeSyncTheme.body(
                      size: 10,
                      weight: FontWeight.w700,
                      color: ShakeSyncColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CountdownRingPainter extends CustomPainter {
  _CountdownRingPainter({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = math.max(7.0, size.width * 0.068);
    final rect =
        Offset(strokeWidth / 2, strokeWidth / 2) &
        Size(size.width - strokeWidth, size.height - strokeWidth);

    final trackPaint = Paint()
      ..color = ShakeSyncColors.surfaceElevated
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawOval(rect, trackPaint);

    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweep = math.pi * 2 * progress;
    canvas.drawArc(rect, -math.pi / 2, sweep, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _CountdownRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Animated 2-player tug-of-war power bar.
class TugOfWarBar extends StatelessWidget {
  const TugOfWarBar({
    super.key,
    required this.leftPlayer,
    required this.rightPlayer,
    required this.currentNickname,
  });

  final RoomPlayer leftPlayer;
  final RoomPlayer rightPlayer;
  final String currentNickname;

  @override
  Widget build(BuildContext context) {
    final total = leftPlayer.score + rightPlayer.score;
    final leftShare = total == 0
        ? 0.5
        : (leftPlayer.score / total).clamp(0.08, 0.92);
    final leftPct = total == 0
        ? 50
        : ((leftPlayer.score / total) * 100).round();
    final rightPct = 100 - leftPct;
    final isTie = leftPlayer.score == rightPlayer.score;

    final lowerMe = currentNickname.toLowerCase();
    final leftIsMe = leftPlayer.nickname.toLowerCase() == lowerMe;
    final rightIsMe = rightPlayer.nickname.toLowerCase() == lowerMe;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    leftIsMe
                        ? '${leftPlayer.nickname} (You)'
                        : leftPlayer.nickname,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ShakeSyncTheme.body(
                      size: 13.5,
                      weight: FontWeight.w700,
                      color: ShakeSyncColors.cyan,
                    ),
                  ),
                  Text(
                    '${leftPlayer.score} pts',
                    style: ShakeSyncTheme.display(
                      size: 26,
                      color: ShakeSyncColors.textPrimary,
                      tabular: true,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: ShakeSyncColors.surfaceElevated,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: ShakeSyncColors.border),
              ),
              child: Text(
                isTie
                    ? 'TIED'
                    : leftPlayer.score > rightPlayer.score
                    ? '$leftPct% LEAD'
                    : '$rightPct% LEAD',
                style: ShakeSyncTheme.display(
                  size: 11,
                  color: ShakeSyncColors.textSecondary,
                  letterSpacing: 0.8,
                  tabular: true,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    rightIsMe
                        ? '${rightPlayer.nickname} (You)'
                        : rightPlayer.nickname,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ShakeSyncTheme.body(
                      size: 13.5,
                      weight: FontWeight.w700,
                      color: ShakeSyncColors.coral,
                    ),
                  ),
                  Text(
                    '${rightPlayer.score} pts',
                    style: ShakeSyncTheme.display(
                      size: 26,
                      color: ShakeSyncColors.textPrimary,
                      tabular: true,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: leftShare),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          builder: (context, share, _) {
            return SizedBox(
              height: 28,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final splitX = constraints.maxWidth * share;
                    return Stack(
                      children: [
                        const Positioned.fill(
                          child: ColoredBox(color: ShakeSyncColors.coral),
                        ),
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: splitX,
                          child: const ColoredBox(color: ShakeSyncColors.cyan),
                        ),
                        Positioned(
                          left: (splitX - 2.5).clamp(
                            0.0,
                            math.max(0.0, constraints.maxWidth - 5),
                          ),
                          top: 0,
                          bottom: 0,
                          width: 5,
                          child: const ColoredBox(
                            color: ShakeSyncColors.background,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Horizontal animated race bars for 3+ player battles or solo sprint mode.
class PlayerRaceBars extends StatelessWidget {
  const PlayerRaceBars({
    super.key,
    required this.players,
    required this.currentNickname,
  });

  final List<RoomPlayer> players;
  final String currentNickname;

  @override
  Widget build(BuildContext context) {
    final maxScore = players.fold<int>(
      1,
      (best, p) => p.score > best ? p.score : best,
    );
    final lowerMe = currentNickname.toLowerCase();

    return Column(
      children: [
        for (var i = 0; i < players.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Builder(
            builder: (context) {
              final player = players[i];
              final isMe = player.nickname.toLowerCase() == lowerMe;
              final color = ShakeSyncColors.playerColorAt(i);
              final ratio = (player.score / maxScore).clamp(0.04, 1.0);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 24,
                        child: Text(
                          '#${i + 1}',
                          style: ShakeSyncTheme.display(
                            size: 13,
                            color: i == 0
                                ? color
                                : ShakeSyncColors.textSecondary,
                            tabular: true,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          isMe ? '${player.nickname} (You)' : player.nickname,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ShakeSyncTheme.body(
                            size: 14,
                            weight: isMe ? FontWeight.w700 : FontWeight.w500,
                            color: ShakeSyncColors.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        '${player.score}',
                        style: ShakeSyncTheme.display(
                          size: 18,
                          color: color,
                          tabular: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Container(
                    height: 12,
                    decoration: BoxDecoration(
                      color: ShakeSyncColors.surfaceInset,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: ShakeSyncColors.border),
                    ),
                    alignment: Alignment.centerLeft,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        end: player.score == 0 ? 0.02 : ratio,
                      ),
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) {
                        return FractionallySizedBox(
                          widthFactor: value,
                          child: Container(
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

/// Interactive shockwave shake pad driven strictly by user shakes/taps.
/// Fires a crisp scale pop and single expanding ring per shake (no idle loops).
class ShakePadButton extends StatefulWidget {
  const ShakePadButton({
    super.key,
    required this.pulseToken,
    required this.lastIntensity,
    required this.onTap,
    required this.sensorActive,
    required this.playerScore,
  });

  final int pulseToken;
  final int lastIntensity;
  final VoidCallback onTap;
  final bool sensorActive;
  final int playerScore;

  @override
  State<ShakePadButton> createState() => _ShakePadButtonState();
}

class _ShakePadButtonState extends State<ShakePadButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
  }

  @override
  void didUpdateWidget(covariant ShakePadButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulseToken != oldWidget.pulseToken) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final isPulsing = widget.pulseToken > 0 && t < 1.0;
        final scale = isPulsing ? 1.0 + (0.045 * math.sin(t * math.pi)) : 1.0;
        final borderColor = isPulsing
            ? Color.lerp(
                ShakeSyncColors.coral,
                ShakeSyncColors.cyan,
                t,
              )!
            : ShakeSyncColors.cyan;

        return Semantics(
          button: true,
          label: 'Tap to shake and score points',
          child: Transform.scale(
            scale: scale,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (isPulsing)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _ShockwavePainter(
                          progress: t,
                          intensity: widget.lastIntensity,
                        ),
                      ),
                    ),
                  ),
                Material(
                  color: ShakeSyncColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    onTap: widget.onTap,
                    borderRadius: BorderRadius.circular(18),
                    splashColor: ShakeSyncColors.cyan.withValues(alpha: 0.22),
                    highlightColor: ShakeSyncColors.cyan.withValues(
                      alpha: 0.12,
                    ),
                    child: CustomPaint(
                      foregroundPainter: _CornerTicksPainter(
                        color: borderColor,
                      ),
                      child: Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(minHeight: 196),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 28,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: borderColor.withValues(alpha: 0.8),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.playerScore.toString(),
                              style: ShakeSyncTheme.display(
                                size: 60,
                                color: ShakeSyncColors.cyan,
                                tabular: true,
                                height: 1.0,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'YOUR SCORE',
                              style: ShakeSyncTheme.body(
                                size: 12,
                                weight: FontWeight.w700,
                                color: ShakeSyncColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: ShakeSyncColors.cyan,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                widget.sensorActive
                                    ? 'SHAKE PHONE OR TAP'
                                    : 'TAP TO SHAKE',
                                style: ShakeSyncTheme.display(
                                  size: 16,
                                  color: ShakeSyncColors.cyanDeep,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              isPulsing
                                  ? '+${widget.lastIntensity} registered'
                                  : 'Keyboard: press Space',
                              style: ShakeSyncTheme.body(
                                size: 12.5,
                                weight: FontWeight.w600,
                                color: isPulsing
                                    ? ShakeSyncColors.coral
                                    : ShakeSyncColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ShockwavePainter extends CustomPainter {
  _ShockwavePainter({
    required this.progress,
    required this.intensity,
  });

  final double progress;
  final int intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final expand = 14.0 * progress;
    final rect = Rect.fromLTWH(
      -expand,
      -expand,
      size.width + expand * 2,
      size.height + expand * 2,
    );
    final opacity = (1.0 - progress).clamp(0.0, 1.0) * 0.65;
    final color = intensity >= 4 ? ShakeSyncColors.coral : ShakeSyncColors.cyan;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(18 + expand * 0.4)),
      Paint()
        ..color = color.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant _ShockwavePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.intensity != intensity;
}
