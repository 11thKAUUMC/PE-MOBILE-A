Future<List<R>> mapBounded<T, R>(
  List<T> items,
  int concurrency,
  Future<R> Function(T) map,
) async {
  if (concurrency < 1) {
    throw ArgumentError.value(concurrency, 'concurrency', 'Must be positive');
  }
  final results = <R>[];
  for (var start = 0; start < items.length; start += concurrency) {
    results.addAll(
      await Future.wait(items.skip(start).take(concurrency).map(map)),
    );
  }
  return results;
}
