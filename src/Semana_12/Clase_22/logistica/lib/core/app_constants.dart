class AppConstants {
  const AppConstants._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://weghgwcjkgwjbzwspgha.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_K6b2skrmJln2wTxTkNlPQg_6AKzGG6Z',
  );

  static const String defaultTripId = 'traslado-001';

  static const double deliveryLatitude = -0.2105;
  static const double deliveryLongitude = -78.4910;

  static const double fallbackOriginLatitude = -0.1807;
  static const double fallbackOriginLongitude = -78.4852;

  static const double brakingThresholdMs2 = 8.0;
  static const Duration brakingMinDuration = Duration(milliseconds: 150);
  static const Duration brakingCooldown = Duration(seconds: 3);
  static const Duration dangerousDrivingWindow = Duration(seconds: 60);
  static const double simulatedBrakePeakMs2 = 14.0;
  static const Duration positionUpdateInterval = Duration(seconds: 15);
}
