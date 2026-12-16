import 'package:logistica/models/acceleration_reading.dart';

abstract class AccelerometerSource {
  Stream<AccelerationReading> get readings;
  SensorSourceMode get currentMode;
  void start();
  void stop();
  void dispose();
}
