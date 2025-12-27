import 'package:flutter/material.dart';
import '../models/network_metrics.dart';
import '../services/network_monitor.dart';

class NetworkSafetyScreen extends StatelessWidget {
  final NetworkMonitor network;
  const NetworkSafetyScreen({super.key, required this.network});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('5G Network Safety Gate')),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.grey[50]!, Colors.white],
          ),
        ),
        child: AnimatedBuilder(
          animation: network,
          builder: (_, _) {
            final s = network.safety;
            final canSend = network.canSendSurgicalCommands;

            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.speed, size: 32, color: Colors.blue),
                              const SizedBox(width: 12),
                              const Text('Live Network Metrics', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                            ],
                          ),
                          const Divider(height: 32),
                          _MetricRow(label: 'Latency', value: '${network.metrics.latencyMs} ms', icon: Icons.timer),
                          _MetricRow(label: 'Jitter', value: '${network.metrics.jitterMs} ms', icon: Icons.shutter_speed),
                          _MetricRow(label: 'Packet Loss', value: '${network.metrics.lossPct.toStringAsFixed(1)}%', icon: Icons.wifi_off),
                          const Divider(height: 32),
                          Row(
                            children: [
                              const Text('Safety State:', style: TextStyle(fontSize: 16)),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _getColor(s),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  s.name.toUpperCase(),
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Text('Command Permission:', style: TextStyle(fontSize: 16)),
                              const SizedBox(width: 8),
                              Text(
                                canSend ? "ALLOWED" : "BLOCKED",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: canSend ? Colors.green : Colors.red,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Safety Thresholds', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                          SizedBox(height: 8),
                          Text('• SAFE: Latency ≤ 20ms, Jitter ≤ 5ms, Loss ≤ 0.5%'),
                          Text('• WARNING: Latency ≤ 50ms, Jitter ≤ 15ms, Loss ≤ 2.0%'),
                          SizedBox(height: 16),
                          Text(
                            'The system continuously checks network performance and only allows surgical commands when the connection is safe.',
                            style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Color _getColor(NetworkSafety s) {
    switch (s) {
      case NetworkSafety.safe:
        return Colors.green;
      case NetworkSafety.warning:
        return Colors.orange;
      case NetworkSafety.unsafe:
        return Colors.red;
    }
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetricRow({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey[600], size: 20),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(fontSize: 16)),
          const Spacer(),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
