import 'package:flutter/material.dart';
import 'services/app_session.dart';
import 'services/network_monitor.dart';
import 'services/vitals_monitor.dart';
import 'services/equipment_status.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'services/sound_service.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize sound service (await it for web reliability)
  await SoundService.init();
  
  runApp(const RemoteSurgeryApp());
}

class RemoteSurgeryApp extends StatefulWidget {
  const RemoteSurgeryApp({super.key});

  @override
  State<RemoteSurgeryApp> createState() => _RemoteSurgeryAppState();
}

class _RemoteSurgeryAppState extends State<RemoteSurgeryApp> {
  final AppSession session = AppSession();
  final NetworkMonitor network = NetworkMonitor();
  final VitalsMonitor vitals = VitalsMonitor();
  final EquipmentStatus equipment = EquipmentStatus();

  @override
  void initState() {
    super.initState();
    // Defer service initialization to after first frame to prevent blocking main thread
    WidgetsBinding.instance.addPostFrameCallback((_) {
      network.start();
      vitals.start();
      equipment.start();
    });
  }

  @override
  void dispose() {
    network.stop();
    vitals.stop();
    equipment.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: session),
        ChangeNotifierProvider.value(value: network),
        ChangeNotifierProvider.value(value: vitals),
        ChangeNotifierProvider.value(value: equipment),
      ],
      child: MaterialApp(
        title: '5G Remote Surgery Demo',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: AnimatedBuilder(
          animation: session,
          builder: (_, _) => session.isLoggedIn
              ? DashboardScreen(session: session, network: network, vitals: vitals, equipment: equipment)
              : LoginScreen(session: session),
        ),
      ),
    );
  }
}
