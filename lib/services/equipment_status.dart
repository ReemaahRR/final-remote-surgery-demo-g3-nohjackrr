import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

class EquipmentStatus extends ChangeNotifier {
  final Random _rng = Random();
  Timer? _timer;

  bool _robotConnected = true;
  bool _cameraConnected = true;
  bool _instrumentReady = true;

  bool get robotConnected => _robotConnected;
  bool get cameraConnected => _cameraConnected;
  bool get instrumentReady => _instrumentReady;

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _tick());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _tick() {
    // Mostly true, occasional drops
    _robotConnected = _rng.nextDouble() > 0.06;
    _cameraConnected = _rng.nextDouble() > 0.04;
    _instrumentReady = _rng.nextDouble() > 0.05;
    notifyListeners();
  }
}
