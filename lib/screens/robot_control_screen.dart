import 'dart:math';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/network_metrics.dart';
import '../services/network_monitor.dart';
import '../services/sound_service.dart';
import '../services/vitals_monitor.dart';
import 'package:provider/provider.dart';

enum Instrument { forceps, scissors, cautery }

extension InstrumentX on Instrument {
  String get label {
    switch (this) {
      case Instrument.forceps: return 'Forceps';
      case Instrument.scissors: return 'Scissors';
      case Instrument.cautery: return 'Cautery';
    }
  }
  IconData get icon {
    switch (this) {
      case Instrument.forceps: return Icons.architecture;
      case Instrument.scissors: return Icons.content_cut;
      case Instrument.cautery: return Icons.flash_on;
    }
  }
}

class RobotControlScreen extends StatefulWidget {
  final NetworkMonitor network;
  const RobotControlScreen({super.key, required this.network});

  @override
  State<RobotControlScreen> createState() => _RobotControlScreenState();
}

class _RobotControlScreenState extends State<RobotControlScreen> {
  final List<String> _log = [];
  bool _busy = false;
  bool _isSessionActive = false;
  bool _isPrecisionMode = false;
  
  Timer? _timer;
  Duration _duration = Duration.zero;
  
  // Dual Arm Cursor positions (-1.0 to 1.0)
  // Left Arm starts slightly left, Right Arm starts slightly right
  double _leftArmX = -0.4;
  double _leftArmY = 0.0;
  double _rightArmX = 0.4;
  double _rightArmY = 0.0;

  bool _leftGripOpen = true;
  bool _rightGripOpen = true;
  Instrument _leftInstrument = Instrument.forceps;
  Instrument _rightInstrument = Instrument.forceps;

  bool _showRemoteSign = false;
  double _signOpacity = 0.0;

  // Alert states for grip buttons
  bool _leftGripOpenAlert = false;
  bool _leftGripCloseAlert = false;
  bool _rightGripOpenAlert = false;
  bool _rightGripCloseAlert = false;

  @override
  void initState() {
    super.initState();
    SoundService.activate(); // Enable audio for this screen
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_isSessionActive) {
        setState(() => _duration += const Duration(seconds: 1));
      }
    });
    widget.network.addListener(_onNetworkChange);
  }

  @override
  void dispose() {
    SoundService.deactivate(); // Stop all audio when leaving screen
    _timer?.cancel();
    widget.network.removeListener(_onNetworkChange);
    super.dispose();
  }

  NetworkSafety _lastSafety = NetworkSafety.safe;
  DateTime _lastAlertAt = DateTime.fromMillisecondsSinceEpoch(0);

  void _onNetworkChange() {
    final currentSafety = widget.network.safety;
    if (currentSafety != _lastSafety) {
      final now = DateTime.now();
      final inCooldown = now.difference(_lastAlertAt).inMilliseconds < 1200;

      // Network alerts no longer play sound - only visual feedback
      if (!inCooldown && (currentSafety == NetworkSafety.warning || currentSafety == NetworkSafety.unsafe)) {
        _lastAlertAt = now;
      }
      _lastSafety = currentSafety;
    }
  }

  Future<void> _sendCommand(String cmd) async {
    final net = widget.network;
    final canSend = net.canSendSurgicalCommands;

    // EMERGENCY_STOP should ALWAYS work, regardless of network status
    if (cmd == 'EMERGENCY_STOP') {
      HapticFeedback.vibrate();
      _isSessionActive = false;
      _showEmergencyDialog();
      return;
    }

    if (!canSend) {
      HapticFeedback.heavyImpact();
      setState(() {
        _log.insert(0, '[BLOCKED] $cmd — Network UNSAFE (${net.metrics}).');
      });
      _showDialog('Command Blocked', 'Network is unsafe. Command blocked to prevent risk.\n\n${net.metrics}');
      return;
    }

    if (_busy && cmd != 'EMERGENCY_STOP') return;
    setState(() => _busy = true);

    // Play sound IMMEDIATELY for responsive feedback
    if (cmd.contains('MOVE')) {
      SoundService.playMove(isFast: !_isPrecisionMode);
    } else if (cmd.contains('INST')) {
      SoundService.playBottleCap();
    }

    final start = DateTime.now();
    final m = net.metrics;

    final delayMs = (m.latencyMs + m.jitterMs + Random().nextInt(15)).clamp(5, 200);
    await Future.delayed(Duration(milliseconds: delayMs));

    final failChance = (m.lossPct / 100.0) + (net.safety == NetworkSafety.warning ? 0.08 : 0.02);
    final failed = Random().nextDouble() < failChance;

    final end = DateTime.now();
    final rtt = end.difference(start).inMilliseconds;

    if (net.safety == NetworkSafety.warning) {
      HapticFeedback.mediumImpact();
    }

    setState(() {
      if (failed) {
        _log.insert(0, '[ERROR] $cmd — Failed (RTT ${rtt}ms).');
      } else {
        _log.insert(0, '[OK] $cmd — Executed (RTT ${rtt}ms).');
        
        final step = _isPrecisionMode ? 0.02 : 0.1;
        if (cmd == 'L_MOVE_UP') _leftArmY = (_leftArmY - step).clamp(-1.0, 1.0);
        if (cmd == 'L_MOVE_DOWN') _leftArmY = (_leftArmY + step).clamp(-1.0, 1.0);
        if (cmd == 'L_MOVE_LEFT') _leftArmX = (_leftArmX - step).clamp(-1.0, 1.0);
        if (cmd == 'L_MOVE_RIGHT') _leftArmX = (_leftArmX + step).clamp(-1.0, 1.0);
        
        if (cmd == 'R_MOVE_UP') _rightArmY = (_rightArmY - step).clamp(-1.0, 1.0);
        if (cmd == 'R_MOVE_DOWN') _rightArmY = (_rightArmY + step).clamp(-1.0, 1.0);
        if (cmd == 'R_MOVE_LEFT') _rightArmX = (_rightArmX - step).clamp(-1.0, 1.0);
        if (cmd == 'R_MOVE_RIGHT') _rightArmX = (_rightArmX + step).clamp(-1.0, 1.0);
        
        if (cmd == 'L_GRIP_OPEN') {
          _leftGripOpen = true;
          HapticFeedback.lightImpact();
        }
        if (cmd == 'L_GRIP_CLOSE') {
          _leftGripOpen = false;
          HapticFeedback.mediumImpact();
        }
        if (cmd == 'R_GRIP_OPEN') {
          _rightGripOpen = true;
          HapticFeedback.lightImpact();
        }
        if (cmd == 'R_GRIP_CLOSE') {
          _rightGripOpen = false;
          HapticFeedback.mediumImpact();
        }
        
        if (cmd.startsWith('L_INST_')) {
          _leftInstrument = Instrument.values.firstWhere((e) => e.name == cmd.split('_').last.toLowerCase());
          HapticFeedback.mediumImpact();
        }
        if (cmd.startsWith('R_INST_')) {
          _rightInstrument = Instrument.values.firstWhere((e) => e.name == cmd.split('_').last.toLowerCase());
          HapticFeedback.mediumImpact();
        }
        
        if (cmd.startsWith('R_INST_')) {
          _rightInstrument = Instrument.values.firstWhere((e) => e.name == cmd.split('_').last.toLowerCase());
          HapticFeedback.mediumImpact();
        }
        
        // Movement haptics
        if (cmd.contains('MOVE')) {
             HapticFeedback.selectionClick();
             // Simulate mechanical hum with a very light vibration if supported
             // Note: vibrate() is usually strong, so we use selectionClick for hum
             // but we can add a medium impact for tool changes
        } else if (cmd.contains('GRIP') || cmd.contains('INST')) {
          HapticFeedback.mediumImpact();
        } else {
          HapticFeedback.lightImpact();
        }
      }
      _busy = false;
    });
  }

  void _showEmergencyDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning, color: Colors.red, size: 32),
            SizedBox(width: 12),
            Expanded(child: Text('EMERGENCY STOP TRIGGERED', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold))),
          ],
        ),
        content: const Text(
          'The surgical robot has been halted immediately.\n\n'
          'All systems are now in safe mode. Please review the situation before restarting.',
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context); // Close dialog
              setState(() {
                _isSessionActive = false; // Ensure session is inactive
                _busy = false; // Reset busy state
                _log.clear(); // Clear log for fresh start
              });
            },
            child: const Text('ACKNOWLEDGE'),
          ),
        ],
      ),
    );
  }

  void _showDialog(String title, String body) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        content: Text(body),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
      ),
    );
  }

  void _triggerRemoteSign() {
    if (_showRemoteSign) return;
    setState(() {
      _showRemoteSign = true;
      _signOpacity = 1.0;
    });
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _signOpacity = 0.0);
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) setState(() => _showRemoteSign = false);
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Remote Robot Control')),
      body: !_isSessionActive
          ? Container(
              color: Colors.black,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.medical_services, size: 80, color: Colors.white54),
                    const SizedBox(height: 24),
                    const Text(
                      'Surgical Robot Standby',
                      style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 48),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                        onPressed: () async {
                          // Unlock audio context FIRST (must be in user gesture)
                          // This now plays the CLICK sound audibly to guarantee unlock
                          await SoundService.unlock();
                          
                          setState(() {
                            _isSessionActive = true;
                            _log.clear();
                            _log.add('System Initialized. Session Started.');
                          });
                        },
                      icon: const Icon(Icons.play_arrow, size: 32),
                      label: const Text('START SURGERY', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                // Video Feed Placeholder
                Container(
                  height: 240,
                  width: double.infinity,
                  color: Colors.black,
                  child: GestureDetector(
              onVerticalDragUpdate: (details) {
                if (details.delta.dy > 10) {
                  _triggerRemoteSign();
                }
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Realistic Brain Image
                  AnimatedScale(
                    scale: (_leftGripOpen && _rightGripOpen) ? 1.0 : 1.05,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    child: Image.asset(
                      'assets/images/realistic_brain_surgery.png',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Center(
                        child: Icon(Icons.videocam_off, color: Colors.white, size: 48),
                      ),
                    ),
                  ),
                  
                  // Left Arm Overlay
                  Positioned.fill(
                    child: _RobotArmCursor(
                      label: 'L',
                      isOpen: _leftGripOpen,
                      instrument: _leftInstrument,
                      posX: _leftArmX,
                      posY: _leftArmY,
                      isPrecision: _isPrecisionMode,
                    ),
                  ),

                  // Right Arm Overlay
                  Positioned.fill(
                    child: _RobotArmCursor(
                      label: 'R',
                      isOpen: _rightGripOpen,
                      instrument: _rightInstrument,
                      posX: _rightArmX,
                      posY: _rightArmY,
                      isPrecision: _isPrecisionMode,
                    ),
                  ),

                  // Vitals Overlay
                  Positioned(
                    top: 16,
                    right: 16,
                    child: Consumer<VitalsMonitor>(
                      builder: (context, monitor, child) {
                        final v = monitor.vitals;
                        return Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('Patient: John Doe', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              _VitalText(label: 'HR', value: '${v.hr}', unit: 'bpm', color: Colors.redAccent),
                              _VitalText(label: 'SpO2', value: '${v.spo2}', unit: '%', color: Colors.blueAccent),
                              _VitalText(label: 'BP', value: '${v.sys}/${v.dia}', unit: 'mmHg', color: Colors.greenAccent),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  // Remote Surgery Sign
                  if (_showRemoteSign)
                    Center(
                      child: AnimatedOpacity(
                        opacity: _signOpacity,
                        duration: const Duration(milliseconds: 500),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: Colors.white30),
                          ),
                          child: const Text(
                            'REMOTE SURGERY',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                      ),
                    ),

                  Positioned(
                    top: 16,
                    left: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.circle, color: Colors.red, size: 10),
                          SizedBox(width: 6),
                          Text('LIVE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 16,
                    right: 16,
                    child: Row(
                      children: [
                        const Icon(Icons.fiber_manual_record, color: Colors.red, size: 12),
                        const SizedBox(width: 6),
                        Text(
                          'REC ${_duration.inHours.toString().padLeft(2, '0')}:${(_duration.inMinutes % 60).toString().padLeft(2, '0')}:${(_duration.inSeconds % 60).toString().padLeft(2, '0')}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12, fontFeatures: [FontFeature.tabularFigures()]),
                        ),
                      ],
                    ),
                  ),

                ],
              ),
            ),
                ),
                Expanded(
                  child: AnimatedBuilder(
                    animation: widget.network,
                    builder: (_, _) {
                      final s = widget.network.safety;
                      final canSend = widget.network.canSendSurgicalCommands;

                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Expanded(
                              child: ListView(
                                children: [
                                  // Controls (Cursor)
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      border: Border.all(color: Colors.grey[300]!),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.all(16),
                                    
                                      child: Column(
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Column(
                                              children: [
                                                IconButton.filled(
                                                  onPressed: () {
                                                    SoundService.playClick();
                                                    setState(() => _isPrecisionMode = false);
                                                  },
                                                  icon: const Icon(Icons.speed),
                                                  style: IconButton.styleFrom(
                                                    backgroundColor: !_isPrecisionMode ? Colors.orange : Colors.grey[200],
                                                    foregroundColor: !_isPrecisionMode ? Colors.white : Colors.grey[600],
                                                    padding: const EdgeInsets.all(12),
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text('FAST', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: !_isPrecisionMode ? Colors.orange : Colors.grey)),
                                              ],
                                            ),
                                            const SizedBox(width: 48),
                                            Column(
                                              children: [
                                                IconButton.filled(
                                                  onPressed: () {
                                                    SoundService.playClick();
                                                    setState(() => _isPrecisionMode = true);
                                                  },
                                                  icon: const Icon(Icons.biotech),
                                                  style: IconButton.styleFrom(
                                                    backgroundColor: _isPrecisionMode ? Colors.blue[700] : Colors.grey[200],
                                                    foregroundColor: _isPrecisionMode ? Colors.white : Colors.grey[600],
                                                    padding: const EdgeInsets.all(12),
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text('SLOW', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _isPrecisionMode ? Colors.blue[700] : Colors.grey)),
                                              ],
                                            ),
                                          ],
                                        ),
                                        const Divider(height: 32),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _HandControl(
                                                label: 'LEFT HAND',
                                                instrument: _leftInstrument,
                                                isOpen: _leftGripOpen,
                                                isOpenAlert: _leftGripOpenAlert,
                                                isCloseAlert: _leftGripCloseAlert,
                                                onUp: () => _sendCommand('L_MOVE_UP'),
                                                onDown: () => _sendCommand('L_MOVE_DOWN'),
                                                onLeft: () => _sendCommand('L_MOVE_LEFT'),
                                                onRight: () => _sendCommand('L_MOVE_RIGHT'),
                                                onGripOpen: () {
                                                  if (_leftGripOpen) {
                                                    setState(() => _leftGripOpenAlert = true);
                                                    Future.delayed(const Duration(milliseconds: 300), () {
                                                      if (mounted) setState(() => _leftGripOpenAlert = false);
                                                    });
                                                  } else {
                                                    _sendCommand('L_GRIP_OPEN');
                                                  }
                                                },
                                                onGripClose: () {
                                                  if (!_leftGripOpen) {
                                                    setState(() => _leftGripCloseAlert = true);
                                                    Future.delayed(const Duration(milliseconds: 300), () {
                                                      if (mounted) setState(() => _leftGripCloseAlert = false);
                                                    });
                                                  } else {
                                                    _sendCommand('L_GRIP_CLOSE');
                                                  }
                                                },
                                                onInstrumentChanged: (inst) => _sendCommand('L_INST_${inst.name.toUpperCase()}'),
                                                busy: _busy,
                                              ),
                                            ),
                                            const VerticalDivider(),
                                            Expanded(
                                              child: _HandControl(
                                                label: 'RIGHT HAND',
                                                instrument: _rightInstrument,
                                                isOpen: _rightGripOpen,
                                                isOpenAlert: _rightGripOpenAlert,
                                                isCloseAlert: _rightGripCloseAlert,
                                                onUp: () => _sendCommand('R_MOVE_UP'),
                                                onDown: () => _sendCommand('R_MOVE_DOWN'),
                                                onLeft: () => _sendCommand('R_MOVE_LEFT'),
                                                onRight: () => _sendCommand('R_MOVE_RIGHT'),
                                                onGripOpen: () {
                                                  if (_rightGripOpen) {
                                                    setState(() => _rightGripOpenAlert = true);
                                                    Future.delayed(const Duration(milliseconds: 300), () {
                                                      if (mounted) setState(() => _rightGripOpenAlert = false);
                                                    });
                                                  } else {
                                                    _sendCommand('R_GRIP_OPEN');
                                                  }
                                                },
                                                onGripClose: () {
                                                  if (!_rightGripOpen) {
                                                    setState(() => _rightGripCloseAlert = true);
                                                    Future.delayed(const Duration(milliseconds: 300), () {
                                                      if (mounted) setState(() => _rightGripCloseAlert = false);
                                                    });
                                                  } else {
                                                    _sendCommand('R_GRIP_CLOSE');
                                                  }
                                                },
                                                onInstrumentChanged: (inst) => _sendCommand('R_INST_${inst.name.toUpperCase()}'),
                                                busy: _busy,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const Divider(height: 32),
                                        FilledButton(
                                          style: FilledButton.styleFrom(backgroundColor: Colors.red, minimumSize: const Size(double.infinity, 48)),
                                          onPressed: () {
                                            // Emergency Stop bypasses busy state
                                            SoundService.playEmergency(); 
                                            _sendCommand('EMERGENCY_STOP');
                                          },
                                          child: const Text('EMERGENCY STOP'),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  // Flat Safety UI (5G Gate)
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      border: Border.all(color: canSend ? Colors.green : Colors.red, width: 2),
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: [
                                        BoxShadow(
                                          color: (canSend ? Colors.green : Colors.red).withValues(alpha: 0.1),
                                          blurRadius: 10,
                                          spreadRadius: 2,
                                        )
                                      ],
                                    ),
                                    child: Row(children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: canSend ? Colors.green[50] : Colors.red[50],
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          canSend ? Icons.gpp_good : Icons.gpp_bad,
                                          color: canSend ? Colors.green : Colors.red,
                                          size: 28,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '5G SAFETY GATE: ${canSend ? "ACTIVE" : "LOCKED"}',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                                color: canSend ? Colors.green[800] : Colors.red[800],
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${widget.network.metrics} • ${s.name.toUpperCase()}',
                                              style: TextStyle(color: Colors.grey[700], fontSize: 12, fontWeight: FontWeight.w500),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: canSend ? Colors.green : Colors.red,
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          canSend ? "SECURE" : "UNSAFE",
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ]),
                                  ),
                                  const SizedBox(height: 12),
                                  // Log (Command Palette)
                                  SizedBox(
                                    height: 200, // Fixed height for log to ensure it's scrollable within the page
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        border: Border.all(color: Colors.grey[300]!),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text('Command Log', style: TextStyle(fontWeight: FontWeight.w600)),
                                          const SizedBox(height: 10),
                                          Expanded(
                                            child: _log.isEmpty
                                                ? const Center(child: Text('No commands sent yet.', style: TextStyle(color: Colors.grey)))
                                                : ListView.separated(
                                                    itemCount: _log.length,
                                                    separatorBuilder: (_, _) => const Divider(height: 1),
                                                    itemBuilder: (_, i) {
                                                      final line = _log[i];
                                                      final isError = line.contains('[BLOCKED]') || line.contains('[ERROR]');
                                                      return Padding(
                                                        padding: const EdgeInsets.symmetric(vertical: 4),
                                                        child: Text(
                                                          line,
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            color: isError ? Colors.red : Colors.black87,
                                                            fontWeight: isError ? FontWeight.bold : FontWeight.normal,
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class _HandControl extends StatelessWidget {
  final String label;
  final Instrument instrument;
  final bool isOpen;
  final bool isOpenAlert;
  final bool isCloseAlert;
  final VoidCallback onUp;
  final VoidCallback onDown;
  final VoidCallback onLeft;
  final VoidCallback onRight;
  final VoidCallback onGripOpen;
  final VoidCallback onGripClose;
  final ValueChanged<Instrument> onInstrumentChanged;
  final bool busy;

  const _HandControl({
    required this.label,
    required this.instrument,
    required this.isOpen,
    required this.isOpenAlert,
    required this.isCloseAlert,
    required this.onUp,
    required this.onDown,
    required this.onLeft,
    required this.onRight,
    required this.onGripOpen,
    required this.onGripClose,
    required this.onInstrumentChanged,
    required this.busy,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.blueGrey, letterSpacing: 1.1)),
        const SizedBox(height: 12),
        _ControlPad(onUp: onUp, onDown: onDown, onLeft: onLeft, onRight: onRight, busy: busy),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _GripButton(
              icon: Icons.unfold_more,
              isSelected: isOpen,
              isAlert: isOpenAlert,
              onPressed: () {
                if (busy) return;
                onGripOpen();
              },
              color: Colors.blue,
            ),
            const SizedBox(width: 12),
            _GripButton(
              icon: Icons.unfold_less,
              isSelected: !isOpen,
              isAlert: isCloseAlert,
              onPressed: () {
                if (busy) return;
                onGripClose();
              },
              color: Colors.blue,
            ),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 48,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: Instrument.values.map((inst) {
                final isSelected = instrument == inst;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    onTap: busy ? null : () => onInstrumentChanged(inst),
                    borderRadius: BorderRadius.circular(12),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.blue[700] : Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: isSelected ? [BoxShadow(color: Colors.blue.withValues(alpha: 0.3), blurRadius: 8, spreadRadius: 1)] : null,
                      ),
                      child: Icon(
                        inst.icon,
                        size: 20,
                        color: isSelected ? Colors.white : Colors.grey[600],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}

class _GripButton extends StatelessWidget {
  final IconData icon;
  final bool isSelected;
  final bool isAlert;
  final VoidCallback? onPressed;
  final Color color;

  const _GripButton({
    required this.icon,
    required this.isSelected,
    this.isAlert = false,
    this.onPressed,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton.filled(
      onPressed: onPressed,
      icon: Icon(icon, size: 22),
      style: IconButton.styleFrom(
        backgroundColor: isAlert ? Colors.red : (isSelected ? color : Colors.grey[200]),
        foregroundColor: (isAlert || isSelected) ? Colors.white : Colors.grey[600],
        padding: const EdgeInsets.all(12),
      ),
    );
  }
}

class _ControlPad extends StatelessWidget {
  final VoidCallback onUp;
  final VoidCallback onDown;
  final VoidCallback onLeft;
  final VoidCallback onRight;
  final bool busy;

  const _ControlPad({
    required this.onUp,
    required this.onDown,
    required this.onLeft,
    required this.onRight,
    required this.busy,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _PadButton(icon: Icons.keyboard_arrow_up, onPressed: () { if (!busy) onUp(); }),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _PadButton(icon: Icons.keyboard_arrow_left, onPressed: () { if (!busy) onLeft(); }),
            const SizedBox(width: 24),
            _PadButton(icon: Icons.keyboard_arrow_right, onPressed: () { if (!busy) onRight(); }),
          ],
        ),
        _PadButton(icon: Icons.keyboard_arrow_down, onPressed: () { if (!busy) onDown(); }),
      ],
    );
  }
}

class _PadButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _PadButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton.filled(
      onPressed: onPressed,
      icon: Icon(icon),
    );
  }
}

class _RobotArmCursor extends StatelessWidget {
  final String label;
  final bool isOpen;
  final Instrument instrument;
  final double posX;
  final double posY;
  final bool isPrecision;

  const _RobotArmCursor({
    required this.label,
    required this.isOpen,
    required this.instrument,
    required this.posX,
    required this.posY,
    required this.isPrecision,
  });

  @override
  Widget build(BuildContext context) {
    final isLeft = label == 'L';
    
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // The Arm Segments (Custom Painted for realistic mechanical look)
        Positioned.fill(
          child: CustomPaint(
            painter: _MechanicalArmPainter(
              posX: posX,
              posY: posY,
              isLeft: isLeft,
            ),
          ),
        ),
        // The End Effector (Claw) - Positioned at the target
        AnimatedAlign(
          duration: Duration(milliseconds: isPrecision ? 100 : 200),
          alignment: Alignment(posX, posY),
          child: _ClawMechanism(
            label: label,
            isOpen: isOpen,
            instrument: instrument,
          ),
        ),
      ],
    );
  }
}

class _MechanicalArmPainter extends CustomPainter {
  final double posX;
  final double posY;
  final bool isLeft;

  _MechanicalArmPainter({required this.posX, required this.posY, required this.isLeft});

  @override
  void paint(Canvas canvas, Size size) {
    // Anchor point (top corner)
    final anchor = Offset(isLeft ? 0 : size.width, 0);
    
    // Target point (converted from Alignment to local coordinates)
    final target = Offset(
      (posX + 1) / 2 * size.width,
      (posY + 1) / 2 * size.height,
    );

    // Simple two-segment arm logic (Inverse Kinematics lite)
    // Joint point (elbow) - we'll just put it halfway for now with a slight bend
    final midX = (anchor.dx + target.dx) / 2;
    final midY = (anchor.dy + target.dy) / 2;
    final elbow = Offset(midX, midY - 20); // Slight upward bend

    // Draw Upper Arm
    _drawSegment(canvas, anchor, elbow, 12, Colors.grey[800]!, Colors.grey[400]!);
    
    // Draw Forearm
    _drawSegment(canvas, elbow, target, 8, Colors.grey[700]!, Colors.grey[300]!);

    // Draw Joints (Shoulder & Elbow)
    _drawJoint(canvas, anchor, 10);
    _drawJoint(canvas, elbow, 8);
    
    // Draw Hydraulic Cylinder
    _drawCylinder(canvas, anchor, elbow);
    
    // Draw Wires
    _drawWire(canvas, anchor, elbow, target);
  }

  void _drawSegment(Canvas canvas, Offset p1, Offset p2, double width, Color c1, Color c2) {
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [c1, c2, c1],
        stops: const [0.0, 0.5, 1.0],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ).createShader(Rect.fromPoints(p1, p2))
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(p1, p2, paint);
  }

  void _drawJoint(Canvas canvas, Offset p, double radius) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.grey[300]!, Colors.grey[900]!],
      ).createShader(Rect.fromCircle(center: p, radius: radius));
    canvas.drawCircle(p, radius, paint);
    
    // Bolt detail
    canvas.drawCircle(p, radius * 0.3, Paint()..color = Colors.black54);
  }

  void _drawCylinder(Canvas canvas, Offset p1, Offset p2) {
    final offset = Offset(5, 5);
    final paint = Paint()
      ..color = Colors.grey[600]!
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(p1 + offset, p2 + offset, paint);
  }

  void _drawWire(Canvas canvas, Offset p1, Offset p2, Offset p3) {
    final path = Path()
      ..moveTo(p1.dx - 2, p1.dy)
      ..quadraticBezierTo(p2.dx - 10, p2.dy - 10, p3.dx - 2, p3.dy);
    canvas.drawPath(path, Paint()..color = Colors.black87..style = PaintingStyle.stroke..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(covariant _MechanicalArmPainter oldDelegate) => 
    oldDelegate.posX != posX || oldDelegate.posY != posY;
}

class _ClawMechanism extends StatefulWidget {
  final String label;
  final bool isOpen;
  final Instrument instrument;

  const _ClawMechanism({required this.label, required this.isOpen, required this.instrument});

  @override
  State<_ClawMechanism> createState() => _ClawMechanismState();
}

class _ClawMechanismState extends State<_ClawMechanism> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _hoverAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    _hoverAnimation = Tween<double>(begin: -3.0, end: 3.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _hoverAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _hoverAnimation.value),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Wrist / End Effector Base
              Container(
                width: 24,
                height: 12,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.grey[900]!, Colors.grey[600]!],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.grey[400]!, width: 0.5),
                ),
              ),
              // Claw Mechanism
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: widget.isOpen ? 48 : 28,
                height: 40,
                child: Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    // Left Claw Finger
                    Positioned(
                      left: 0,
                      child: Transform.rotate(
                        angle: widget.isOpen ? -0.4 : 0.1,
                        child: Container(
                          width: 12,
                          height: 35,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.green[900]!, Colors.green[600]!],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(2),
                              bottomLeft: Radius.circular(15),
                              topRight: Radius.circular(6),
                            ),
                            boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 3, offset: Offset(-1, 2))],
                          ),
                        ),
                      ),
                    ),
                    // Right Claw Finger
                    Positioned(
                      right: 0,
                      child: Transform.rotate(
                        angle: widget.isOpen ? 0.4 : -0.1,
                        child: Container(
                          width: 12,
                          height: 35,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.green[600]!, Colors.green[900]!],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            borderRadius: const BorderRadius.only(
                              topRight: Radius.circular(2),
                              bottomRight: Radius.circular(15),
                              topLeft: Radius.circular(6),
                            ),
                            boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 3, offset: Offset(1, 2))],
                          ),
                        ),
                      ),
                    ),
                    // Center Hub
                    Positioned(
                      top: 8,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.black87, width: 2),
                          gradient: const RadialGradient(
                            colors: [Colors.white, Colors.grey],
                            center: Alignment(-0.3, -0.3),
                          ),
                          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 5)],
                        ),
                        child: Center(
                          child: Icon(
                            widget.instrument.icon,
                            size: 18,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ),
                    // Label Badge
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.blue[700],
                          shape: BoxShape.circle,
                          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 2)],
                          border: Border.all(color: Colors.white, width: 1),
                        ),
                        child: Text(
                          widget.label,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _VitalText extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final Color color;

  const _VitalText({
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold),
        ),
        Text(
          value,
          style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold),
        ),
        Text(
          ' $unit',
          style: const TextStyle(color: Colors.white54, fontSize: 10),
        ),
      ],
    );
  }
}
