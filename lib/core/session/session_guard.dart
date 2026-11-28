class SessionGuard {
  const SessionGuard(this.snapshot);

  final ({int generation, bool ok}) Function() snapshot;

  bool allows(int generation) {
    final current = snapshot();
    return current.ok && current.generation == generation;
  }
}
