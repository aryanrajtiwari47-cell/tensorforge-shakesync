# ShakeSync

**Team TensorForge** · LightHouse × Serverpod Hackathon (Track 01: "Here, Together")

ShakeSync is a real-time, multi-device motion battle game built with **Flutter** and **Serverpod 4**. One player opens a room, shares a 4-digit code, and everyone shakes their phone (or taps / presses `Space` on laptop/web) until the server-authoritative clock hits zero.

- **Live Deployment Target:** https://tensorforge-shakesync.serverpod.space/ (`tensorforge-shakesync`)
- **Repository:** https://github.com/aryanrajtiwari47-cell/tensorforge-shakesync

## Problem & Track 01 Fit

Shared in-person moments lose energy when everyone stares at separate screens with sign-up walls and laggy local state. ShakeSync removes every barrier:

- **Zero-friction join (<5 seconds):** Nickname-only entry with a 4-digit room code. No accounts or passwords required.
- **Here, Together synchronization:** Every player sees live lobby joins, countdown ticks, tug-of-war power shifts, and the final winner simultaneously over Serverpod real-time streams.
- **Device-inclusive controls:** Physical phones use gravity-removed accelerometer shake detection (`sensors_plus`), while laptops, web browsers, and emulators share the exact same live match with an instant tap pad and `Space` key support.

## Architecture

3-package Serverpod 4 monorepo:

- `shakesync_server/` — PostgreSQL models (`lib/src/models/*.spy.yaml`), `ShakeSyncEndpoint` (`lib/src/endpoints/shakesync_endpoint.dart`), database migrations, and server config.
- `shakesync_client/` — Generated Serverpod client protocol (never hand-edited).
- `shakesync_flutter/` — Cross-platform Flutter UI, `GameController` state management, `ShakeDetector` (`sensors_plus`), and custom broadcast HUD widgets.

### Data Models (`shakesync_server/lib/src/models/`)

| Model | Storage | Purpose |
| --- | --- | --- |
| `GameRoom` | PostgreSQL (`game_room`) | Unique 4-digit `code`, lifecycle `status` (`waiting` / `live` / `ended`), `hostNickname`, `durationSeconds`, timestamps, and final winner/tie summary. |
| `RoomPlayer` | PostgreSQL (`room_player`) | Per-room player rows with unique `(roomCode, nickname)` constraint, atomic `score`, `isHost`, and `joinedAt`. |
| `MatchEvent` | Streaming DTO | Real-time snapshot (`roomCode`, `status`, `remainingSeconds`, sorted `players`, winner metadata) pushed over `session.messages`. |
| `ShakeSyncException` | Serializable Exception | Typed domain errors (`room_not_found`, `match_ended`, `nickname_taken`, etc.) surfaced cleanly to clients. |

### Key Engineering Guarantees

- **Server-authoritative countdown:** `startMatch` launches a single in-memory timer per room (guarded against duplicates and orphan leaks) computing remaining time from PostgreSQL `startedAt` and `durationSeconds` in UTC, opening fresh Serverpod sessions per tick.
- **Atomic, tamper-resistant scoring:** `registerShake` clamps `intensity` to `1..5` and executes a single parameterized PostgreSQL `UPDATE ... FROM game_room` checking `status = 'live'` and active clock bounds.
- **Consistent real-time streaming:** `watchRoom` subscribes to `session.messages.createStream<MatchEvent>` before reading the initial snapshot, eliminating race gaps on join and reconnect.

## Features

1. **Home / Join:** Anonymous nickname entry, match length presets (`15s` / `20s` / `30s`), Create Room, Join Room by 4-digit code, and Leaderboard access.
2. **Lobby (`waiting`):** Large shareable 4-digit room code card with clipboard copy, live player roster, connection indicator, and host Start Match trigger (supports solo test mode on 1 device).
3. **Live Battle (`live`):** Sweeping countdown ring (shifts to coral in the final 5 seconds), animated tug-of-war bar (2 players), sorted race bars (3+ players), solo sprint meter (1 player), live accelerometer sensing with threshold + debounce, and large `TAP TO SHAKE` / `Space` fallback pad.
4. **Results & Leaderboard (`ended`):** Winner celebration card (or Draw banner for ties), final rankings, one-tap Rematch / New Room, and persistent PostgreSQL Leaderboard (`getLeaderboard`).

## Local Run

Prerequisites: Flutter SDK, Dart SDK, and Serverpod CLI (`4.2.0`).

1. Start the project in **Serverpod App Studio** (or via CLI in `shakesync_server`):
   ```sh
   cd shakesync_server
   serverpod runner start
   ```
   The runner launches embedded PostgreSQL, applies migrations automatically, watches files for code generation, and runs the API (`http://localhost:8080`), Insights (`http://localhost:8081`), and Web (`http://localhost:8082`) servers.

2. Verify static analysis and tests:
   ```sh
   cd shakesync_server && dart analyze && dart test
   cd ../shakesync_client && dart analyze
   cd ../shakesync_flutter && dart analyze && flutter test
   ```

3. Build the Flutter web bundle for server hosting (optional local preview of production serving):
   ```sh
   cd shakesync_server
   serverpod run flutter_build
   ```

> **Note:** `shakesync_server/config/passwords.yaml` and `.scloud/` are excluded by `.gitignore`. Never commit API keys, tokens, or secrets.

## 3-Minute Live Demo Script

1. **Open ShakeSync side by side** on 2 phones (or 1 phone + 1 desktop browser / Serverpod App Studio preview).
2. **Host creates a room** (nickname `Host`, `20s`) and reads aloud the 4-digit code (e.g. `4821`).
3. **Second device joins** with code `4821` and watch it appear instantaneously in the host's live lobby roster.
4. **Start Match** — shake the phone while tapping / smashing `Space` on desktop. Watch the tug-of-war bar swing in real time and the countdown ring shift to coral at 5 seconds.
5. **Show Results & Leaderboard** — winner celebration locks in atomically from PostgreSQL, then open **Leaderboard** to prove persistence across sessions and devices.
6. **Bonus resilience check:** Try joining the ended room code again to show the clean server error banner.

## Deployment (Serverpod Cloud)

Deploy using **Serverpod App Studio** (**Publish to Cloud** in the side panel) targeting project ID `tensorforge-shakesync`, or via CLI:

```sh
cd shakesync_server
scloud deploy
```

Live target: **https://tensorforge-shakesync.serverpod.space/**
