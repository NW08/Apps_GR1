enum AppRole {
  driver,
  supervisor;

  String get label => switch (this) {
    AppRole.driver => 'Conductor',
    AppRole.supervisor => 'Supervisor',
  };
}
