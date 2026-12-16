import 'package:flutter/foundation.dart';
import 'package:logistica/core/app_constants.dart';
import 'package:logistica/models/acceleration_reading.dart';

@immutable
class BrakingDetection {
  const BrakingDetection({
    required this.peakMagnitude,
    required this.detectedAt,
    required this.source,
    required this.isDangerousDriving,
  });

  final double peakMagnitude;
  final DateTime detectedAt;
  final SensorSourceMode source;
  final bool isDangerousDriving;
}

class BrakingDetector {
  BrakingDetector({
    this.thresholdMs2 = AppConstants.brakingThresholdMs2,
    this.minDuration = AppConstants.brakingMinDuration,
    this.cooldown = AppConstants.brakingCooldown,
    this.dangerousWindow = AppConstants.dangerousDrivingWindow,
  });

  final double thresholdMs2;
  final Duration minDuration;
  final Duration cooldown;
  final Duration dangerousWindow;

  DateTime? _candidateStart;
  double _candidatePeak = 0.0;
  DateTime? _lastDetectedAt;
  final List<DateTime> _recentBrakes = <DateTime>[];

  BrakingDetection? processReading(AccelerationReading reading) {
    final lastDetectedAt = _lastDetectedAt;
    if (lastDetectedAt != null &&
        reading.timestamp.difference(lastDetectedAt) < cooldown) {
      _clearCandidate();
      return null;
    }

    if (reading.magnitude < thresholdMs2) {
      _clearCandidate();
      return null;
    }

    if (_candidateStart == null) {
      _candidateStart = reading.timestamp;
      _candidatePeak = reading.magnitude;
    } else if (reading.magnitude > _candidatePeak) {
      _candidatePeak = reading.magnitude;
    }

    final sustained = reading.timestamp.difference(_candidateStart!);
    if (sustained < minDuration) {
      return null;
    }

    _recentBrakes.removeWhere(
      (timestamp) => reading.timestamp.difference(timestamp) >= dangerousWindow,
    );
    final isDangerousDriving = _recentBrakes.isNotEmpty;

    final detection = BrakingDetection(
      peakMagnitude: _candidatePeak,
      detectedAt: reading.timestamp,
      source: reading.source,
      isDangerousDriving: isDangerousDriving,
    );

    _recentBrakes.add(reading.timestamp);
    _lastDetectedAt = reading.timestamp;
    _clearCandidate();
    return detection;
  }

  void reset() {
    _clearCandidate();
    _lastDetectedAt = null;
    _recentBrakes.clear();
  }

  void _clearCandidate() {
    _candidateStart = null;
    _candidatePeak = 0.0;
  }
}
