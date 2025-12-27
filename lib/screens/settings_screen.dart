import 'package:flutter/material.dart';
import '../services/app_session.dart';
import '../services/sound_service.dart';

class SettingsScreen extends StatefulWidget {
  final AppSession session;

  const SettingsScreen({super.key, required this.session});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _idController;
  late TextEditingController _passwordController;
  // Removed _soundEnabled - only robot sounds matter

  @override
  void initState() {
    super.initState();
    SoundService.activate();
    SoundService.unlock(); // Unlock audio when entering settings
    final user = widget.session.user;
    _nameController = TextEditingController(text: user?.username ?? '');
    _emailController = TextEditingController(text: 'doctor@hospital.com'); // Mock email
    _idController = TextEditingController(text: 'DOC-8842'); // Mock ID
    _passwordController = TextEditingController(text: '********');
  }

  @override
  void dispose() {
    SoundService.deactivate(); // Stop audio when leaving settings
    _nameController.dispose();
    _emailController.dispose();
    _idController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _saveSettings() {
    // Update robot sound setting
    // (isSoundEnabled is kept for compatibility but not used)
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Settings Saved Successfully'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionHeader(title: 'Audio Settings'),
          SwitchListTile(
            title: const Text('Robotic Arm Sounds'),
            subtitle: const Text('Enable mechanical servo motor sounds during robot movement'),
            value: SoundService.isRobotSoundEnabled,
            onChanged: (val) {
              setState(() {
                SoundService.isRobotSoundEnabled = val;
              });
              if (val) {
                SoundService.playPreviewMove(); // Play preview
              }
            },
            secondary: Icon(SoundService.isRobotSoundEnabled ? Icons.volume_up : Icons.volume_off),
          ),
          SwitchListTile(
            title: const Text('Instrument Click Sound'),
            subtitle: const Text('Play "pop" sound when selecting instruments'),
            value: SoundService.isBottleCapSoundEnabled,
            onChanged: (val) {
              setState(() {
                SoundService.isBottleCapSoundEnabled = val;
              });
              if (val) {
                SoundService.playBottleCap(); // Play preview
              }
            },
            secondary: Icon(SoundService.isBottleCapSoundEnabled ? Icons.music_note : Icons.music_off),
          ),
          const Divider(height: 32),
          _SectionHeader(title: 'Profile Management'),
          const SizedBox(height: 8),
          _ProfileField(label: 'Full Name', controller: _nameController, icon: Icons.person),
          _ProfileField(label: 'Email Address', controller: _emailController, icon: Icons.email),
          _ProfileField(label: 'Doctor ID', controller: _idController, icon: Icons.badge),
          _ProfileField(label: 'Password', controller: _passwordController, icon: Icons.lock, obscureText: true),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _saveSettings,
            icon: const Icon(Icons.save),
            label: const Text('Save Changes'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: Theme.of(context).primaryColor,
          fontWeight: FontWeight.bold,
          fontSize: 12,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _ProfileField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final IconData icon;
  final bool obscureText;

  const _ProfileField({
    required this.label,
    required this.controller,
    required this.icon,
    this.obscureText = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
          filled: true,
          fillColor: Colors.grey[50],
        ),
      ),
    );
  }
}
