enum NetworkSafety { safe, warning, unsafe }

class NetworkMetrics {
  final int latencyMs;
  final int jitterMs;
  final double lossPct; // 0-100
  const NetworkMetrics({required this.latencyMs, required this.jitterMs, required this.lossPct});

  @override
  String toString() => 'lat=$latencyMs ms, jit=$jitterMs ms, loss=${lossPct.toStringAsFixed(1)}%';
}
