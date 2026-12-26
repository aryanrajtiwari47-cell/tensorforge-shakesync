// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/game_controller.dart';
import '../theme/shakesync_theme.dart';
import '../widgets/hud_widgets.dart';

/// Entry screen: anonymous nickname entry, Create Room, Join Room by 4-digit
/// code, and persistent Leaderboard access.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final GameController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _nicknameController = TextEditingController();
  final _codeController = TextEditingController();
  final _codeFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.controller.nickname.isNotEmpty) {
      _nicknameController.text = widget.controller.nickname;
    }
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _codeController.dispose();
    _codeFocusNode.dispose();
    super.dispose();
  }

  void _onCreate() {
    widget.controller.createRoom(_nicknameController.text);
  }

  void _onJoin() {
    widget.controller.joinRoom(_codeController.text, _nicknameController.text);
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 780;
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isWide ? 32 : 20,
                  vertical: 20,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isWide ? 940 : 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _TopBar(
                        onLeaderboard: ctrl.openLeaderboard,
                      ),
                      SizedBox(height: isWide ? 36 : 24),
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Expanded(
                              flex: 5,
                              child: _BrandIntro(isWide: true),
                            ),
                            const SizedBox(width: 40),
                            Expanded(
                              flex: 5,
                              child: _buildActionConsole(ctrl),
                            ),
                          ],
                        )
                      else ...[
                        const _BrandIntro(isWide: false),
                        const SizedBox(height: 24),
                        _buildActionConsole(ctrl),
                      ],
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

  Widget _buildActionConsole(GameController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ctrl.errorMessage != null) ...[
          ErrorBanner(
            message: ctrl.errorMessage!,
            onDismiss: ctrl.clearError,
          ),
          const SizedBox(height: 16),
        ],
        ArenaPanel(
          cornerTicks: true,
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'PLAYER CALLSIGN',
                style: ShakeSyncTheme.body(
                  size: 12,
                  weight: FontWeight.w700,
                  color: ShakeSyncColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _nicknameController,
                maxLength: 20,
                textInputAction: TextInputAction.next,
                onChanged: (_) => ctrl.clearError(),
                onSubmitted: (_) => _codeFocusNode.requestFocus(),
                decoration: const InputDecoration(
                  hintText: 'Your nickname',
                  counterText: '',
                  prefixIcon: Icon(
                    Icons.person_outline_rounded,
                    color: ShakeSyncColors.textSecondary,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'MATCH LENGTH',
                style: ShakeSyncTheme.body(
                  size: 12,
                  weight: FontWeight.w700,
                  color: ShakeSyncColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (
                    var i = 0;
                    i < GameController.durationPresets.length;
                    i++
                  ) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _DurationChip(
                        seconds: GameController.durationPresets[i],
                        selected:
                            ctrl.selectedDuration ==
                            GameController.durationPresets[i],
                        onTap: () => ctrl.setSelectedDuration(
                          GameController.durationPresets[i],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: ctrl.isBusy ? null : _onCreate,
                child: ctrl.isBusy
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: ShakeSyncColors.cyanDeep,
                        ),
                      )
                    : const Text('CREATE ROOM'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ArenaPanel(
          padding: const EdgeInsets.all(20),
          backgroundColor: ShakeSyncColors.surfaceInset,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'JOIN EXISTING ROOM',
                style: ShakeSyncTheme.body(
                  size: 12,
                  weight: FontWeight.w700,
                  color: ShakeSyncColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _codeController,
                      focusNode: _codeFocusNode,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      textAlign: TextAlign.center,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      style: ShakeSyncTheme.display(
                        size: 22,
                        letterSpacing: 6.0,
                        tabular: true,
                      ),
                      onChanged: (_) => ctrl.clearError(),
                      onSubmitted: (_) => _onJoin(),
                      decoration: const InputDecoration(
                        hintText: '0000',
                        counterText: '',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: ctrl.isBusy ? null : _onJoin,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(124, 52),
                      side: const BorderSide(
                        color: ShakeSyncColors.coral,
                        width: 1.5,
                      ),
                      foregroundColor: ShakeSyncColors.textPrimary,
                    ),
                    child: const Text('JOIN ROOM'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onLeaderboard});

  final VoidCallback onLeaderboard;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const ShakeSyncMark(size: 38),
        const SizedBox(width: 12),
        Text(
          'SHAKESYNC',
          style: ShakeSyncTheme.display(
            size: 19,
            letterSpacing: 1.4,
          ),
        ),
        const Spacer(),
        OutlinedButton.icon(
          onPressed: onLeaderboard,
          icon: const Icon(
            Icons.leaderboard_rounded,
            size: 18,
            color: ShakeSyncColors.cyan,
          ),
          label: const Text('Leaderboard'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            textStyle: ShakeSyncTheme.body(
              size: 13.5,
              weight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _BrandIntro extends StatelessWidget {
  const _BrandIntro({required this.isWide});

  final bool isWide;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isWide) const SizedBox(height: 18),
        Text(
          'SHAKE.\nSYNC.\nWIN.',
          style: ShakeSyncTheme.display(
            size: isWide ? 64 : 44,
            height: 0.96,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Head-to-head real-time motion battles across phones and laptops. Enter a nickname, share a 4-digit code, and race until the server clock hits zero.',
          style: ShakeSyncTheme.body(
            size: isWide ? 16 : 14.5,
            color: ShakeSyncColors.textSecondary,
            height: 1.5,
          ),
        ),
        if (isWide) ...[
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ShakeSyncColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ShakeSyncColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BUILT FOR LIVE ROOMS',
                  style: ShakeSyncTheme.display(
                    size: 12,
                    color: ShakeSyncColors.cyan,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 10),
                const _SpecLine(
                  color: ShakeSyncColors.cyan,
                  text: 'Server-authoritative timer over Serverpod streams',
                ),
                const SizedBox(height: 6),
                const _SpecLine(
                  color: ShakeSyncColors.coral,
                  text: 'Atomic PostgreSQL scoring with 1 to 5 intensity cap',
                ),
                const SizedBox(height: 6),
                const _SpecLine(
                  color: ShakeSyncColors.live,
                  text: 'Accelerometer motion input plus instant tap fallback',
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SpecLine extends StatelessWidget {
  const _SpecLine({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: ShakeSyncTheme.body(
              size: 13.5,
              color: ShakeSyncColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _DurationChip extends StatelessWidget {
  const _DurationChip({
    required this.seconds,
    required this.selected,
    required this.onTap,
  });

  final int seconds;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$seconds second match',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? ShakeSyncColors.cyan.withValues(alpha: 0.14)
                : ShakeSyncColors.surfaceInset,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? ShakeSyncColors.cyan : ShakeSyncColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Text(
            '${seconds}s',
            style: ShakeSyncTheme.display(
              size: 16,
              color: selected
                  ? ShakeSyncColors.cyan
                  : ShakeSyncColors.textSecondary,
              tabular: true,
            ),
          ),
        ),
      ),
    );
  }
}
