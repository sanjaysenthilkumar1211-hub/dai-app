/// A time‑bounded sliding window that auto‑prunes stale entries.
class RollingWindow<T> {
  final Duration windowSize;
  final List<(DateTime, T)> _entries = [];

  RollingWindow({required this.windowSize});

  /// Insert [value] at [time].
  void add(DateTime time, T value) {
    _entries.add((time, value));
    _prune();
  }

  void _prune() {
    final cutoff = DateTime.now().subtract(windowSize);
    _entries.removeWhere((e) => e.$1.isBefore(cutoff));
  }

  /// All entries still inside the window.
  List<(DateTime, T)> get entries {
    _prune();
    return List.unmodifiable(_entries);
  }

  void clear() => _entries.clear();

  int get length {
    _prune();
    return _entries.length;
  }

  bool get isEmpty => length == 0;
}
