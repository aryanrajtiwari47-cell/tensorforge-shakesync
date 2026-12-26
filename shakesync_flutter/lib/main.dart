// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'client.dart';
import 'screens/battle_screen.dart';
import 'screens/home_screen.dart';
import 'screens/leaderboard_screen.dart';
import 'screens/lobby_screen.dart';
import 'screens/results_screen.dart';
import 'state/game_controller.dart';
import 'theme/shakesync_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeClient();
  runApp(ShakeSyncApp(controller: GameController(client: client)));
}

class ShakeSyncApp extends StatefulWidget {
  const ShakeSyncApp({super.key, required this.controller});

  final GameController controller;

  @override
  State<ShakeSyncApp> createState() => _ShakeSyncAppState();
}

class _ShakeSyncAppState extends State<ShakeSyncApp> {
  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ShakeSync',
      debugShowCheckedModeBanner: false,
      theme: ShakeSyncTheme.build(),
      home: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final screen = switch (widget.controller.view) {
            AppView.home => HomeScreen(
              key: const ValueKey('home'),
              controller: widget.controller,
            ),
            AppView.lobby => LobbyScreen(
              key: const ValueKey('lobby'),
              controller: widget.controller,
            ),
            AppView.battle => BattleScreen(
              key: const ValueKey('battle'),
              controller: widget.controller,
            ),
            AppView.results => ResultsScreen(
              key: const ValueKey('results'),
              controller: widget.controller,
            ),
            AppView.leaderboard => LeaderboardScreen(
              key: const ValueKey('leaderboard'),
              controller: widget.controller,
            ),
          };

          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: screen,
          );
        },
      ),
    );
  }
}
