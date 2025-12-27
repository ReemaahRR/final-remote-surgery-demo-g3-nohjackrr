import 'package:flutter/material.dart';

class PastSurgeriesScreen extends StatelessWidget {
  const PastSurgeriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Surgery Records'),
      ),
      body: Container(
        color: Colors.grey[50], // Flat, off-white background
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Text(
                'Past Surgeries & Recordings',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
            _SurgeryRecordItem(
              date: 'Oct 24, 2024',
              time: '09:30 AM',
              patientName: 'Jane Doe',
              procedure: 'Glioblastoma Resection',
              duration: '4h 15m',
            ),
            const SizedBox(height: 12),
            _SurgeryRecordItem(
              date: 'Oct 22, 2024',
              time: '02:00 PM',
              patientName: 'Robert Smith',
              procedure: 'Deep Brain Stimulation',
              duration: '2h 45m',
            ),
            const SizedBox(height: 12),
            _SurgeryRecordItem(
              date: 'Oct 18, 2024',
              time: '11:15 AM',
              patientName: 'Emily White',
              procedure: 'Tumor Biopsy',
              duration: '1h 30m',
            ),
          ],
        ),
      ),
    );
  }
}

class _SurgeryRecordItem extends StatelessWidget {
  final String date;
  final String time;
  final String patientName;
  final String procedure;
  final String duration;

  const _SurgeryRecordItem({
    required this.date,
    required this.time,
    required this.patientName,
    required this.procedure,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                date,
                style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w600),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Recorded',
                  style: TextStyle(color: Colors.blue[700], fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            procedure,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text('Patient: $patientName'),
          const SizedBox(height: 4),
          Text('Surgeon: Dr. Jackie Chan'),
          const Divider(height: 24),
          Row(
            children: [
              Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
              const SizedBox(width: 4),
              Text('$time • $duration', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
              const Spacer(),
              FilledButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Opening Recording Player...')),
                  );
                },
                icon: const Icon(Icons.play_circle_outline, size: 18),
                label: const Text('View Recording'),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: Colors.blueGrey[800],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
