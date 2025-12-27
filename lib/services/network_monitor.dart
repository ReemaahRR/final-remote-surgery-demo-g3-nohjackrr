import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/network_metrics.dart';

/// Simulated network monitor (offline workable).
/// If you want, later you can replace the simulation with real measurements.
class NetworkMonitor extends ChangeNotifier {
  final Random _rng = Random();
  Timer? _timer;

  NetworkMetrics _metrics = const NetworkMetrics(latencyMs: 18, jitterMs: 3, lossPct: 0);
  NetworkMetrics get metrics => _metrics;

  // Thresholds for prototype “URLLC-style safety gating”
  // (You can justify these as demo thresholds in your report.)
  int safeLatencyMax = 20;
  int safeJitterMax = 5;
  double safeLossMax = 0.5;

  int warnLatencyMax = 50;
  int warnJitterMax = 15;
  double warnLossMax = 2.0;

  NetworkSafety get safety {
    final m = _metrics;
    final isSafe = m.latencyMs <= safeLatencyMax && m.jitterMs <= safeJitterMax && m.lossPct <= safeLossMax;
    if (isSafe) return NetworkSafety.safe;

    final isWarn = m.latencyMs <= warnLatencyMax && m.jitterMs <= warnJitterMax && m.lossPct <= warnLossMax;
    if (isWarn) return NetworkSafety.warning;

    return NetworkSafety.unsafe;
  }

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _tick() {
    // Latency around 5–15ms (Safe 5G), jitter around 1–3ms.
    final latency = 5 + _rng.nextInt(10);
    final jitter = 1 + _rng.nextInt(3);

    // Loss: mostly 0, sometimes spikes
    final roll = _rng.nextDouble();
    final loss = (roll < 0.85)
        ? 0.0
        : (roll < 0.95)
            ? _rng.nextDouble() * 2.0
            : 2.0 + _rng.nextDouble() * 5.0;

    _metrics = NetworkMetrics(latencyMs: latency, jitterMs: jitter, lossPct: loss);
    notifyListeners();
  }

  /// Feature #9: allow command only when SAFE (strict gating)
  bool get canSendSurgicalCommands => safety == NetworkSafety.safe;
}
