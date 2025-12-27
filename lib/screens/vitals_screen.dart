import 'package:flutter/material.dart';
import '../services/vitals_monitor.dart';

class VitalsScreen extends StatelessWidget {
  final VitalsMonitor vitals;
  const VitalsScreen({super.key, required this.vitals});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vitals Monitoring')),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.grey[50]!, Colors.white],
          ),
        ),
        child: AnimatedBuilder(
          animation: vitals,
          builder: (_, _) {
            final v = vitals.vitals;
            return SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: LinearGradient(
                            colors: [Colors.blue[700]!, Colors.blue[900]!],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: Colors.white.withValues(alpha: 0.2),
                              child: const Icon(Icons.person, size: 35, color: Colors.white),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    vitals.patient.name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      _PatientTag(label: 'ID: ${vitals.patient.id}'),
                                      const SizedBox(width: 8),
                                      _PatientTag(label: '${vitals.patient.age}Y'),
                                      const SizedBox(width: 8),
                                      _PatientTag(label: vitals.patient.gender),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.monitor_heart, size: 32, color: Colors.red),
                                SizedBox(width: 12),
                                Text('Live Patient Vitals', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                              ],
                            ),
                            const Divider(height: 32),
                            _VitalsRow(label: 'Heart Rate', value: '${v.hr}', unit: 'bpm', icon: Icons.favorite),
                            _VitalsRow(label: 'SpO₂', value: '${v.spo2}', unit: '%', icon: Icons.air),
                            _VitalsRow(label: 'Blood Pressure', value: '${v.sys}/${v.dia}', unit: 'mmHg', icon: Icons.compress),
                            _VitalsRow(label: 'Temperature', value: v.temp.toStringAsFixed(1), unit: '°C', icon: Icons.thermostat),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (vitals.alert != null)
                      Card(
                        color: Colors.red[50],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.red[200]!),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const Icon(Icons.warning, color: Colors.red, size: 32),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(
                                  vitals.alert!,
                                  style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Card(
                        color: Colors.green[50],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.green[200]!),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.green, size: 32),
                              SizedBox(width: 16),
                              Text(
                                'Vitals Stable. No critical alerts.',
                                style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                    const Text(
                      'Real-time monitoring with automated anomaly detection.',
                      style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _VitalsRow extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final IconData icon;

  const _VitalsRow({required this.label, required this.value, required this.unit, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.red[50],
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.red[700], size: 24),
          ),
          const SizedBox(width: 16),
          Text(label, style: const TextStyle(fontSize: 16)),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(width: 4),
              Text(unit, style: TextStyle(fontSize: 14, color: Colors.grey[600])),
            ],
          ),
        ],
      ),
    );
  }
}

class _PatientTag extends StatelessWidget {
  final String label;
  const _PatientTag({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
      ),
    );
  }
}
