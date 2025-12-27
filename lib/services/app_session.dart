import 'package:flutter/material.dart';
import '../models/app_user.dart';

class AppSession extends ChangeNotifier {
  AppUser? user;

  bool get isLoggedIn => user != null;

  void login(String username, String password) {
    // Simple demo RBAC:
    // surgeon / surgeon123 -> Surgeon
    // doctor / doctor123 -> Doctor
    // staff / staff123 -> Staff
    final u = username.trim().toLowerCase();
    final p = password.trim();

    if (u == 'surgeon' && p == 'surgeon123') {
      user = const AppUser('Dr. Jackie Chan', UserRole.surgeon);
    } else if (u == 'doctor' && p == 'doctor123') {
      user = const AppUser('Dr. Jackie Chan', UserRole.doctor);
    } else if (u == 'staff' && p == 'staff123') {
      user = const AppUser('Nurse Sarah', UserRole.staff);
    } else {
      throw Exception('Invalid login. Try surgeon/surgeon123, doctor/doctor123, staff/staff123.');
    }
    notifyListeners();
  }

  void logout() {
    user = null;
    notifyListeners();
  }
}
