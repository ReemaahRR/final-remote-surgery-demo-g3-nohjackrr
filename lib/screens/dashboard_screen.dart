import 'package:flutter/material.dart';
import '../models/app_user.dart';
import '../models/network_metrics.dart';
import '../services/app_session.dart';
import '../services/network_monitor.dart';
import '../services/vitals_monitor.dart';
import '../services/equipment_status.dart';
import 'network_safety_screen.dart';
import 'vitals_screen.dart';
import 'robot_control_screen.dart';
import 'progress_screen.dart';
import 'recording_log_screen.dart';
import 'settings_screen.dart';
import 'past_surgeries_screen.dart';

class DashboardScreen extends StatelessWidget {
  final AppSession session;
  final NetworkMonitor network;
  final VitalsMonitor vitals;
  final EquipmentStatus equipment;

  const DashboardScreen({
    super.key,
    required this.session,
    required this.network,
    required this.vitals,
    required this.equipment,
  });

  @override
  Widget build(BuildContext context) {
    final role = session.user!.role;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Surgery Dashboard'),
        actions: [
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => SettingsScreen(session: session)),
            ),
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
          ),
          IconButton(
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Confirm Logout'),
                  content: const Text('Are you sure you want to log out?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        session.logout();
                      },
                      child: const Text('Logout'),
                    ),
                  ],
                ),
              );
            },
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.blue[50]!,
              Colors.white,
            ],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Only rebuild the status cards that actually change
              AnimatedBuilder(
                animation: Listenable.merge([network, vitals]),
                builder: (_, _) => _TopStatusCard(user: session.user!, network: network, vitals: vitals),
              ),
              const SizedBox(height: 16),
              AnimatedBuilder(
                animation: equipment,
                builder: (_, _) => _EquipmentCard(equipment: equipment),
              ),
              const SizedBox(height: 16),
              const _RecentAlertsCard(),
              const SizedBox(height: 16),
              // Feature tiles don't need to rebuild - they're static
              LayoutBuilder(
                builder: (context, constraints) {
                  final itemWidth = (constraints.maxWidth - 16) / 2; // Auto-calculate width for 2 columns
                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    alignment: WrapAlignment.center,
                    children: [
                      _FeatureTile(
                        width: itemWidth,
                        title: 'Network Safety',
                        subtitle: '5G Gate & Feedback',
                        icon: Icons.network_check,
                        color: Colors.blue,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => NetworkSafetyScreen(network: network),
                          ),
                        ),
                      ),
                      _FeatureTile(
                        width: itemWidth,
                        title: 'Vitals Monitor',
                        subtitle: 'Real-time Alerts',
                        icon: Icons.monitor_heart,
                        color: Colors.red,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => VitalsScreen(vitals: vitals),
                          ),
                        ),
                      ),
                      _FeatureTile(
                        width: itemWidth,
                        title: 'Robot Control',
                        subtitle: 'Remote Operation',
                        icon: Icons.precision_manufacturing,
                        color: Colors.green,
                        onTap: (role == UserRole.surgeon)
                            ? () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => RobotControlScreen(network: network),
                                  ),
                                )
                            : null,
                      ),
                      _FeatureTile(
                        width: itemWidth,
                        title: 'Surgery Progress',
                        subtitle: 'Workflow Tracking',
                        icon: Icons.timeline,
                        color: Colors.orange,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ProgressScreen(),
                          ),
                        ),
                      ),
                      _FeatureTile(
                        width: itemWidth,
                        title: 'Active Recording',
                        subtitle: 'Start/Stop Log',
                        icon: Icons.fiber_manual_record,
                        color: Colors.redAccent,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RecordingLogScreen(),
                          ),
                        ),
                      ),
                      _FeatureTile(
                        width: itemWidth,
                        title: 'Surgery Records',
                        subtitle: 'Past Audits',
                        icon: Icons.video_library,
                        color: Colors.purple,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PastSurgeriesScreen(),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  role == UserRole.surgeon
                      ? 'RBAC: Surgeon Access Granted'
                      : 'RBAC: Restricted Access (Surgeon Only)',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: role == UserRole.surgeon ? Colors.green[700] : Colors.grey[600],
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

class _TopStatusCard extends StatelessWidget {
  final AppUser user;
  final NetworkMonitor network;
  final VitalsMonitor vitals;

  const _TopStatusCard({required this.user, required this.network, required this.vitals});

  @override
  Widget build(BuildContext context) {
    final s = network.safety;
    final safetyColor = switch (s) {
      NetworkSafety.safe => Colors.green,
      NetworkSafety.warning => Colors.orange,
      NetworkSafety.unsafe => Colors.red,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  child: Text(
                    user.username[0].toUpperCase(),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.username,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Text(
                      user.role.name.toUpperCase(),
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: safetyColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: safetyColor),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.signal_cellular_alt, color: safetyColor, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        s.name.toUpperCase(),
                        style: TextStyle(color: safetyColor, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _VitalsItem(label: 'HR', value: '${vitals.vitals.hr}', unit: 'bpm'),
                _VitalsItem(label: 'SpO₂', value: '${vitals.vitals.spo2}', unit: '%'),
                _VitalsItem(label: 'BP', value: '${vitals.vitals.sys}/${vitals.vitals.dia}', unit: ''),
              ],
            ),
            if (vitals.alert != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red[200]!),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber, color: Colors.red),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        vitals.alert!,
                        style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _VitalsItem extends StatelessWidget {
  final String label;
  final String value;
  final String unit;

  const _VitalsItem({required this.label, required this.value, required this.unit});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 2),
              Text(unit, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            ],
          ],
        ),
      ],
    );
  }
}

class _EquipmentCard extends StatelessWidget {
  final EquipmentStatus equipment;
  const _EquipmentCard({required this.equipment});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Equipment Status', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(4)),
                  child: const Text('System Optimal', style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatusIndicator(label: 'Robot', isReady: equipment.robotConnected),
                _StatusIndicator(label: 'Camera', isReady: equipment.cameraConnected),
                _StatusIndicator(label: 'Instruments', isReady: equipment.instrumentReady),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _TechSpec(label: 'Battery', value: '98%', icon: Icons.battery_full, color: Colors.green),
                _TechSpec(label: 'Temp', value: '36°C', icon: Icons.thermostat, color: Colors.orange),
                _TechSpec(label: 'Latency', value: '12ms', icon: Icons.speed, color: Colors.blue),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TechSpec extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _TechSpec({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[600])),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ],
        ),
      ],
    );
  }
}

class _RecentAlertsCard extends StatelessWidget {
  const _RecentAlertsCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Recent System Alerts', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            const SizedBox(height: 12),
            _AlertItem(time: '10:42 AM', message: 'Network jitter spike detected (15ms)', type: 'warning'),
            const Divider(),
            _AlertItem(time: '10:30 AM', message: 'Surgeon login verified', type: 'info'),
            const Divider(),
            _AlertItem(time: '10:15 AM', message: 'System calibration complete', type: 'success'),
          ],
        ),
      ),
    );
  }
}

class _AlertItem extends StatelessWidget {
  final String time;
  final String message;
  final String type;

  const _AlertItem({required this.time, required this.message, required this.type});

  @override
  Widget build(BuildContext context) {
    final color = switch (type) {
      'warning' => Colors.orange,
      'error' => Colors.red,
      'success' => Colors.green,
      _ => Colors.blue,
    };

    return Row(
      children: [
        Text(time, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
        const SizedBox(width: 12),
        Icon(Icons.circle, size: 8, color: color),
        const SizedBox(width: 12),
        Expanded(child: Text(message, style: const TextStyle(fontSize: 13))),
      ],
    );
  }
}

class _StatusIndicator extends StatelessWidget {
  final String label;
  final bool isReady;

  const _StatusIndicator({required this.label, required this.isReady});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(
          isReady ? Icons.check_circle : Icons.cancel,
          color: isReady ? Colors.green : Colors.red,
          size: 28,
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final double? width;
  // Removed unused height parameter

  const _FeatureTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width ?? 160,
      height: 160,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: onTap != null ? color.withValues(alpha: 0.1) : Colors.grey[200],
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 32,
                    color: onTap != null ? color : Colors.grey,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: onTap != null ? Colors.black87 : Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: onTap != null ? Colors.grey[600] : Colors.grey[400],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
