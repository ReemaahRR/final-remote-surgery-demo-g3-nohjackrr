import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/sound_service.dart';

class RecordingLogScreen extends StatefulWidget {
  const RecordingLogScreen({super.key});

  @override
  State<RecordingLogScreen> createState() => _RecordingLogScreenState();
}

class _RecordingLogScreenState extends State<RecordingLogScreen> {
  final List<String> logs = [];
  bool recording = false;

  @override
  void initState() {
    super.initState();
    SoundService.activate();
  }

  @override
  void dispose() {
    SoundService.deactivate();
    super.dispose();
  }

  void toggleRecording() {
    // Play sound - fire and forget
    if (recording) {
      SoundService.playStopRecording();
    } else {
      SoundService.playStartRecording();
    }
    HapticFeedback.selectionClick();
    setState(() {
      recording = !recording;
      final now = DateTime.now();
      logs.insert(0, recording ? 'Recording STARTED @ $now' : 'Recording STOPPED @ $now');
    });
  }

  void addMarker() {
    final now = DateTime.now();
    setState(() => logs.insert(0, 'Marker added @ $now (e.g., key event)'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recording & Review Log')),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.grey[50]!, Colors.white],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: recording ? Colors.red[100] : Colors.grey[200],
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.fiber_manual_record,
                          color: recording ? Colors.red : Colors.grey,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              recording ? 'RECORDING' : 'IDLE',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: recording ? Colors.red : Colors.grey[700],
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              recording ? 'Session is active' : 'Ready to record',
                              style: TextStyle(color: Colors.grey[600], fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: toggleRecording,
                        icon: Icon(recording ? Icons.stop : Icons.play_arrow),
                        label: Text(recording ? 'Stop' : 'Start'),
                        style: FilledButton.styleFrom(
                          backgroundColor: recording ? Colors.red : Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (recording)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: addMarker,
                      icon: const Icon(Icons.flag),
                      label: const Text('Add Event Marker'),
                    ),
                  ),
                ),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Session Log', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                        const Divider(),
                        Expanded(
                          child: logs.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.history, size: 48, color: Colors.grey[300]),
                                      const SizedBox(height: 16),
                                      Text('No logs yet.', style: TextStyle(color: Colors.grey[500])),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: logs.length,
                                  itemBuilder: (_, i) => ListTile(
                                    dense: true,
                                    leading: const Icon(Icons.circle, size: 8, color: Colors.grey),
                                    title: Text(logs[i]),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
