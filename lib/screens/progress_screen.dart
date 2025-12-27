import 'package:flutter/material.dart';

enum SurgeryPhase { prep, incision, removal, closure, completed }

extension SurgeryPhaseX on SurgeryPhase {
  String get label {
    switch (this) {
      case SurgeryPhase.prep:
        return 'Preparation';
      case SurgeryPhase.incision:
        return 'Incision';
      case SurgeryPhase.removal:
        return 'Removal';
      case SurgeryPhase.closure:
        return 'Closure';
      case SurgeryPhase.completed:
        return 'Completed';
    }
  }
}

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  SurgeryPhase phase = SurgeryPhase.prep;

  // Mock checklist for Preparation phase
  final Map<String, bool> _prepChecklist = {
    'Patient Vitals Stable': true,
    'Anesthesia Administered': true,
    'Sterile Field Established': true,
    'Robot Calibrated': true,
    'Team Ready': false,
  };

  Future<void> _confirmPhaseChange(SurgeryPhase newPhase) async {
    if (newPhase == phase) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Phase Change'),
        content: Text('Are you sure you want to move to ${newPhase.label}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => phase = newPhase);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Surgery Progress Tracking'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        color: Colors.grey[50], // Flat background
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Medical Summary Card (Flat)
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            radius: 24,
                            backgroundColor: Colors.blue,
                            child: Icon(Icons.person, color: Colors.white, size: 28),
                          ),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('JOHN DOE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                              Text('ID: #8492-A  |  45M', style: TextStyle(color: Colors.blueGrey[600], fontSize: 14)),
                            ],
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.red, width: 2),
                            ),
                            child: const Text('CRITICAL', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w900, fontSize: 12)),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      const _DetailRow(label: 'Condition', value: 'Glioblastoma Multiforme (GBM)'),
                      const _DetailRow(label: 'Location', value: 'Right Frontal Lobe'),
                      const _DetailRow(label: 'Allergies', value: 'Penicillin'),
                      const _DetailRow(label: 'Blood Type', value: 'O+'),
                      const SizedBox(height: 8),
                      const Text('Attending Surgeon: Dr. Jackie Chan', style: TextStyle(fontStyle: FontStyle.italic, color: Colors.blueGrey)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              
              // Phase Control (Custom Stepper)
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Current Phase', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 80,
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        scrollDirection: Axis.horizontal,
                        itemCount: SurgeryPhase.values.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final p = SurgeryPhase.values[index];
                          final isSelected = p == phase;
                          return GestureDetector(
                            onTap: () => _confirmPhaseChange(p),
                            child: Container(
                              width: 100, // Fixed width for uniformity
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: isSelected ? Colors.blue[600] : Colors.grey[100],
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: isSelected ? Colors.blue[600]! : Colors.grey[300]!),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _getPhaseIcon(p),
                                    color: isSelected ? Colors.white : Colors.grey[600],
                                    size: 24,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    p.label,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: isSelected ? Colors.white : Colors.grey[600],
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Preparation Checklist (Only visible in Prep phase)
              if (phase == SurgeryPhase.prep) ...[
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Pre-Op Checklist', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 8),
                      ..._prepChecklist.entries.map((entry) {
                        final isChecked = entry.value;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: InkWell(
                            onTap: () => setState(() => _prepChecklist[entry.key] = !isChecked),
                            borderRadius: BorderRadius.circular(8),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: isChecked ? Colors.blue[600] : Colors.grey[50],
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isChecked ? Colors.blue[600]! : Colors.grey[300]!,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isChecked ? Icons.check_circle : Icons.radio_button_unchecked,
                                    color: isChecked ? Colors.white : Colors.grey[400],
                                    size: 24,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      entry.key,
                                      style: TextStyle(
                                        color: isChecked ? Colors.white : Colors.black87,
                                        fontWeight: isChecked ? FontWeight.bold : FontWeight.w500,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                  if (isChecked)
                                    const Icon(Icons.check, color: Colors.white, size: 16),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // Timeline (Flat)
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: SurgeryPhase.values.length,
                itemBuilder: (context, index) {
                  final p = SurgeryPhase.values[index];
                  final isCompleted = index < phase.index;
                  final isCurrent = index == phase.index;

                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            Container(
                              width: 2,
                              height: 20,
                              color: index == 0 ? Colors.transparent : Colors.grey[300],
                            ),
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isCompleted
                                    ? Colors.green
                                    : (isCurrent ? Colors.blue : Colors.white),
                                border: Border.all(
                                  color: isCompleted
                                      ? Colors.green
                                      : (isCurrent ? Colors.blue : Colors.grey[400]!),
                                  width: 2,
                                ),
                              ),
                              child: isCompleted
                                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                                  : null,
                            ),
                            Expanded(
                              child: Container(
                                width: 2,
                                color: index == SurgeryPhase.values.length - 1
                                    ? Colors.transparent
                                    : Colors.grey[300],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Container(
                            height: 64, // Fixed height to help with centering
                            alignment: Alignment.centerLeft,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  p.label,
                                  style: TextStyle(
                                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                                    fontSize: 16,
                                    color: isCurrent ? Colors.black : Colors.grey[600],
                                  ),
                                ),
                                if (isCurrent && p != SurgeryPhase.completed) ...[
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.blue[50],
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      'In Progress...',
                                      style: TextStyle(color: Colors.blue[800], fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              
              const SizedBox(height: 32),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getPhaseIcon(SurgeryPhase p) {
    switch (p) {
      case SurgeryPhase.prep: return Icons.checklist;
      case SurgeryPhase.incision: return Icons.content_cut;
      case SurgeryPhase.removal: return Icons.healing;
      case SurgeryPhase.closure: return Icons.medical_services;
      case SurgeryPhase.completed: return Icons.check_circle;
    }
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: TextStyle(fontWeight: FontWeight.w600, color: Colors.blueGrey[700]),
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}
