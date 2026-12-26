import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Availability state for hardware accelerometer shake detection.
enum SensorAvailability {
  idle,
  active,
  unavailable,
}

/// Cross-platform accelerometer shake detector with threshold gating,
/// debounce protection, and graceful fallback when no sensor exists.
class ShakeDetector {
  ShakeDetector({
    this.threshold = 12.0,
    this.debounce = const Duration(milliseconds: 220),
    this.samplingPeriod = SensorInterval.gameInterval,
  });

  /// Minimum gravity-removed acceleration magnitude (m/s^2) to count a shake.
  final double threshold;

  /// Minimum interval between consecutive registered shakes.
  final Duration debounce;

  /// Requested sensor sampling cadence.
  final Duration samplingPeriod;

  StreamSubscription<UserAccelerometerEvent>? _subscription;
  DateTime _lastTrigger = DateTime.fromMillisecondsSinceEpoch(0);
  SensorAvailability _availability = SensorAvailability.idle;

  SensorAvailability get availability => _availability;

  /// Maps acceleration magnitude above [threshold] to an intensity in `1..5`.
  static int intensityFromMagnitude(double magnitude, double threshold) {
    final excess = (magnitude - threshold).clamp(0.0, 28.0);
    return (1 + (excess / 6.0).floor()).clamp(1, 5);
  }

  /// Starts listening for shake events. Calls [onAvailabilityChanged] when
  /// sensor availability is determined and never throws on desktop/web hosts
  /// without accelerometer hardware.
  void start({
    required void Function(int intensity) onShake,
    required void Function(SensorAvailability state) onAvailabilityChanged,
  }) {
    stop();

    if (!_platformSupportsAccelerometer()) {
      _setAvailability(SensorAvailability.unavailable, onAvailabilityChanged);
      return;
    }

    try {
      var receivedSample = false;
      _subscription =
          userAccelerometerEventStream(
            samplingPeriod: samplingPeriod,
          ).listen(
            (event) {
              if (!receivedSample) {
                receivedSample = true;
                _setAvailability(
                  SensorAvailability.active,
                  onAvailabilityChanged,
                );
              }

              final magnitude = sqrt(
                event.x * event.x + event.y * event.y + event.z * event.z,
              );
              if (magnitude < threshold) return;

              final now = DateTime.now();
              if (now.difference(_lastTrigger) < debounce) return;
              _lastTrigger = now;

              onShake(intensityFromMagnitude(magnitude, threshold));
            },
            onError: (_) {
              _setAvailability(
                SensorAvailability.unavailable,
                onAvailabilityChanged,
              );
              stop();
            },
            cancelOnError: true,
          );

      // Web browsers without motion sensors may stay silent without throwing.
      if (kIsWeb) {
        Future<void>.delayed(const Duration(seconds: 2), () {
          if (!receivedSample && _availability == SensorAvailability.idle) {
            _setAvailability(
              SensorAvailability.unavailable,
              onAvailabilityChanged,
            );
          }
        });
      }
    } catch (_) {
      _setAvailability(SensorAvailability.unavailable, onAvailabilityChanged);
    }
  }

  bool _platformSupportsAccelerometer() {
    if (kIsWeb) return true;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
        return true;
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
      case TargetPlatform.windows:
      case TargetPlatform.fuchsia:
        return false;
    }
  }

  void _setAvailability(
    SensorAvailability next,
    void Function(SensorAvailability state) onAvailabilityChanged,
  ) {
    if (_availability == next) return;
    _availability = next;
    onAvailabilityChanged(next);
  }

  void stop() {
    final sub = _subscription;
    _subscription = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }
  }

  void dispose() {
    stop();
  }
}
