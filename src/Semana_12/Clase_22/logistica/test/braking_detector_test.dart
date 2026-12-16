import 'package:flutter_test/flutter_test.dart';
import 'package:logistica/domain/braking_detector.dart';
import 'package:logistica/models/acceleration_reading.dart';

AccelerationReading _reading(
  double magnitude,
  DateTime timestamp, {
  SensorSourceMode source = SensorSourceMode.real,
}) {
  return AccelerationReading(
    x: 0.0,
    y: magnitude == 0.0 ? 0.0 : -magnitude,
    z: 0.0,
    magnitude: magnitude,
    timestamp: timestamp,
    source: source,
  );
}

void main() {
  group('BrakingDetector', () {
    final baseTime = DateTime(2026, 4, 15, 10, 0, 0);

    test('returns null for resting or below-threshold readings', () {
      final detector = BrakingDetector();

      expect(detector.processReading(_reading(0.0, baseTime)), isNull);
      expect(
        detector.processReading(
          _reading(3.5, baseTime.add(const Duration(milliseconds: 100))),
        ),
        isNull,
      );
      expect(
        detector.processReading(
          _reading(7.99, baseTime.add(const Duration(milliseconds: 300))),
        ),
        isNull,
      );
    });

    test('ignores brief spike shorter than minDuration', () {
      final detector = BrakingDetector();

      expect(detector.processReading(_reading(12.0, baseTime)), isNull);
      expect(
        detector.processReading(
          _reading(13.0, baseTime.add(const Duration(milliseconds: 100))),
        ),
        isNull,
      );
      // Cae por debajo del umbral antes de los 150 ms mínimos.
      expect(
        detector.processReading(
          _reading(2.0, baseTime.add(const Duration(milliseconds: 140))),
        ),
        isNull,
      );
      expect(
        detector.processReading(
          _reading(11.0, baseTime.add(const Duration(milliseconds: 200))),
        ),
        isNull,
      );
    });

    test(
      'detects isolated brake when sustained >= minDuration and tracks peak magnitude',
      () {
        final detector = BrakingDetector();

        expect(detector.processReading(_reading(9.5, baseTime)), isNull);
        expect(
          detector.processReading(
            _reading(14.2, baseTime.add(const Duration(milliseconds: 80))),
          ),
          isNull,
        );

        final detection = detector.processReading(
          _reading(
            11.0,
            baseTime.add(const Duration(milliseconds: 160)),
            source: SensorSourceMode.simulated,
          ),
        );

        expect(detection, isNotNull);
        expect(detection!.peakMagnitude, 14.2);
        expect(detection.source, SensorSourceMode.simulated);
        expect(detection.isDangerousDriving, isFalse);
      },
    );

    test('ignores samples during cooldown so one brake is not double-counted', () {
      final detector = BrakingDetector();

      expect(detector.processReading(_reading(12.0, baseTime)), isNull);
      final first = detector.processReading(
        _reading(13.0, baseTime.add(const Duration(milliseconds: 200))),
      );
      expect(first, isNotNull);
      expect(first!.isDangerousDriving, isFalse);

      // Muestras fuertes dentro del cooldown de 3 s.
      expect(
        detector.processReading(
          _reading(15.0, baseTime.add(const Duration(milliseconds: 500))),
        ),
        isNull,
      );
      expect(
        detector.processReading(
          _reading(15.0, baseTime.add(const Duration(seconds: 2))),
        ),
        isNull,
      );
      expect(
        detector.processReading(
          _reading(15.0, baseTime.add(const Duration(milliseconds: 2900))),
        ),
        isNull,
      );
    });

    test('second brake after > 60 seconds is still isolated', () {
      final detector = BrakingDetector();

      expect(detector.processReading(_reading(11.0, baseTime)), isNull);
      final first = detector.processReading(
        _reading(11.5, baseTime.add(const Duration(milliseconds: 180))),
      );
      expect(first, isNotNull);
      expect(first!.isDangerousDriving, isFalse);

      final laterStart = baseTime.add(const Duration(seconds: 62));
      expect(detector.processReading(_reading(12.0, laterStart)), isNull);
      final second = detector.processReading(
        _reading(12.5, laterStart.add(const Duration(milliseconds: 180))),
      );
      expect(second, isNotNull);
      expect(second!.isDangerousDriving, isFalse);
    });

    test('second brake within < 60 seconds after cooldown flags dangerous driving', () {
      final detector = BrakingDetector();

      expect(detector.processReading(_reading(11.0, baseTime)), isNull);
      final first = detector.processReading(
        _reading(12.0, baseTime.add(const Duration(milliseconds: 180))),
      );
      expect(first, isNotNull);
      expect(first!.isDangerousDriving, isFalse);

      final secondStart = baseTime.add(const Duration(seconds: 10));
      expect(detector.processReading(_reading(13.0, secondStart)), isNull);
      final second = detector.processReading(
        _reading(14.0, secondStart.add(const Duration(milliseconds: 180))),
      );
      expect(second, isNotNull);
      expect(second!.isDangerousDriving, isTrue);
      expect(second.peakMagnitude, 14.0);
    });
  });
}
