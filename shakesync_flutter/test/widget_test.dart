import 'package:flutter_test/flutter_test.dart';
import 'package:shakesync/services/shake_detector.dart';

void main() {
  group('ShakeDetector.intensityFromMagnitude', () {
    test('clamps minimum magnitude at threshold to intensity 1', () {
      expect(ShakeDetector.intensityFromMagnitude(12.0, 12.0), 1);
      expect(ShakeDetector.intensityFromMagnitude(15.0, 12.0), 1);
    });

    test('scales moderate shake magnitudes smoothly', () {
      expect(ShakeDetector.intensityFromMagnitude(18.5, 12.0), 2);
      expect(ShakeDetector.intensityFromMagnitude(25.0, 12.0), 3);
      expect(ShakeDetector.intensityFromMagnitude(31.0, 12.0), 4);
    });

    test('clamps extreme acceleration magnitudes to intensity 5', () {
      expect(ShakeDetector.intensityFromMagnitude(45.0, 12.0), 5);
      expect(ShakeDetector.intensityFromMagnitude(120.0, 12.0), 5);
    });
  });
}
