import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/vitals.dart';
import '../models/patient.dart';


class VitalsMonitor extends ChangeNotifier {
  final Random _rng = Random();
  Timer? _timer;

  Vitals _v = const Vitals(hr: 78, spo2: 98, sys: 120, dia: 80, temp: 36.8);
  Vitals get vitals => _v;

  final Patient patient = const Patient(
    name: 'John Doe',
    id: 'PT-8829',
    age: 45,
    gender: 'Male',
  );

  String? _alert;
  String? get alert => _alert;

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _tick() {
    // Simulate “normal” with occasional anomalies
    int hr = 60 + _rng.nextInt(55); // 60-114
    int spo2 = 94 + _rng.nextInt(6); // 94-99
    int sys = 105 + _rng.nextInt(45); // 105-149
    int dia = 65 + _rng.nextInt(30); // 65-94
    double temp = 36.3 + _rng.nextDouble() * 1.2; // 36.3-37.5

    // Occasionally push abnormal values
    if (_rng.nextDouble() < 0.08) hr = 130 + _rng.nextInt(25);
    if (_rng.nextDouble() < 0.05) spo2 = 88 + _rng.nextInt(5);
    if (_rng.nextDouble() < 0.06) sys = 160 + _rng.nextInt(25);

    _v = Vitals(hr: hr, spo2: spo2, sys: sys, dia: dia, temp: temp);

    // Simple alert logic
    _alert = null;
    if (spo2 < 92) _alert = 'ALERT: Low SpO₂ detected (<92%).';
    if (hr > 120) _alert = 'ALERT: Tachycardia detected (HR > 120 bpm).';
    if (sys > 160) _alert = 'ALERT: Hypertension detected (Sys > 160 mmHg).';

    if (_alert != null) {
      // Light warning feedback
      HapticFeedback.mediumImpact();
    }

    notifyListeners();
  }
}
