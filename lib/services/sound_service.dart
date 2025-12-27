import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';

class SoundService {
  static bool isRobotSoundEnabled = true;
  static bool isBottleCapSoundEnabled = false; 
  static bool _unlocked = false;
  static bool _unlocking = false;

  // Audio Pool for Servo Sounds (allows overlapping)
  static final List<AudioPlayer> _servoPool = List.generate(3, (i) => AudioPlayer(playerId: 'servo_$i'));
  static int _poolIndex = 0;

  // Dedicated Emergency Player
  static final AudioPlayer _emergency = AudioPlayer(playerId: 'emergency');
  
  static Timer? _robotSoundTimer;
  static bool _isActive = true;

  // Asset Constants
  static const String _assetServo = 'audio/servo.mp3';
  static const String _assetBottleCap = 'audio/click.mp3';
  static const String _assetEmergency = 'audio/emergency.mp3';

  static Future<void> init() async {
    if (!kIsWeb) return;

    try {
      // Initialize Servo Pool
      for (final player in _servoPool) {
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setSource(AssetSource(_assetServo));
        await player.setVolume(1.0);
      }

      // Initialize Emergency Player
      await _emergency.setPlayerMode(PlayerMode.lowLatency);
      await _emergency.setReleaseMode(ReleaseMode.stop);
      await _emergency.setSource(AssetSource(_assetEmergency));
      await _emergency.setVolume(1.0);
      
      debugPrint('SoundService: ✅ Audio Pool Initialized');
    } catch (e) {
      debugPrint('SoundService: Init error: $e');
    }
  }

  static void activate() {
    _isActive = true;
    debugPrint('SoundService: 🟢 Activated');
  }

  static void deactivate() {
    _isActive = false;
    for (final player in _servoPool) {
      player.stop();
    }
    _emergency.stop();
    _robotSoundTimer?.cancel();
    debugPrint('SoundService: 🔴 Deactivated');
  }

  /// Unlock audio context. Must be called on FIRST user interaction.
  /// CRITICAL: Safari requires AUDIBLE sound (volume > 0) to unlock.
  static Future<void> unlock() async {
    if (!kIsWeb) return;
    if (_unlocked || _unlocking) return;
    
    _unlocking = true;
    debugPrint('SoundService: 🔓 Unlocking Audio Pool with AUDIBLE sound...');
    
    try {
      // STRATEGY: Play a real, audible sound to unlock the context.
      // We use the 'click' sound because it's short and natural for a button press.
      
      // 1. Play Click on Emergency Player (it's always ready)
      await _emergency.setVolume(1.0); // MUST BE AUDIBLE
      await _emergency.setSource(AssetSource(_assetBottleCap));
      await _emergency.resume();
      
      // 2. "Warm up" the servo pool (set source but don't play yet, or play silent)
      // Note: Once context is unlocked by _emergency, these should work.
      for (final player in _servoPool) {
        await player.setSource(AssetSource(_assetServo));
        await player.setVolume(1.0); 
      }

      _unlocked = true;
      debugPrint('SoundService: ✅ Audio Unlocked!');
    } catch (e) {
      debugPrint('SoundService: Unlock error: $e');
      _unlocked = true; 
    } finally {
      _unlocking = false;
    }
  }

  static Future<void> _playSafe(AudioPlayer player, String asset, {double rate = 1.0, double volume = 1.0}) async {
    try {
      // FORCE RELOAD: Use play() instead of resume() to ensure fresh start
      // This is less efficient but much more reliable if state is desynced
      await player.setSource(AssetSource(asset));
      await player.setPlaybackRate(rate);
      await player.setVolume(volume);
      await player.play(AssetSource(asset)); 
    } catch (e) {
      debugPrint('SoundService: Error playing $asset: $e');
    }
  }

  static void _playRobot(String assetPath, {double rate = 1.0}) {
    if (!kIsWeb || !_isActive || !_unlocked) return;
    // Removed isRobotSoundEnabled check for servo to ensure it always tries to play if active
    if (assetPath == _assetServo && !isRobotSoundEnabled) return;
    // Removed isBottleCapSoundEnabled check for click to ensure it always plays

    // Round-robin selection for Servo Pool
    final player = _servoPool[_poolIndex];
    _poolIndex = (_poolIndex + 1) % _servoPool.length;

    // RELIABLE PLAYBACK WITH DURATION CONTROL:
    // User wants shorter sound. 150ms was too short (silence).
    // 250ms is the safe "sweet spot" for web latency vs shortness.
    _playSafe(player, assetPath, rate: rate).then((_) {
      if (assetPath == _assetServo) {
        Future.delayed(const Duration(milliseconds: 250), () {
          if (_isActive) {
            player.stop(); 
          }
        });
      }
    });
  }

  // Public Methods

  static void playMove({bool isFast = false}) {
    final rate = isFast ? 1.5 : 1.0;
    _playRobot(_assetServo, rate: rate);
  }
  
  static void playBottleCap() {
    _playRobot(_assetBottleCap); 
  }
  
  static void playClick() {
    // ALWAYS play click. Logic bug fixed.
    if (!kIsWeb || !_isActive) return;
    _playRobot(_assetBottleCap);
  }
  
  static void playPreviewMove() {
    if (!kIsWeb || !_unlocked) return;
    final player = _servoPool[0];
    _playSafe(player, _assetServo);
  }
  
  static void playEmergency() {
    if (!kIsWeb || !_unlocked) return;
    debugPrint('SoundService: 🚨 EMERGENCY STOP');
    
    // Stop all servo sounds immediately to clear the stage
    for (final player in _servoPool) {
      player.stop();
    }
    
    // Play emergency sound with high priority on dedicated player
    // Ensure volume is maxed and we use play() for immediate trigger
    _emergency.setVolume(1.0);
    _emergency.seek(Duration.zero); // Reset to start
    _emergency.play(AssetSource(_assetEmergency));
  }
  
  // Legacy stubs
  static void playGrip() {}
  static void playAlert() {}
  static void playBeep() {}
  static void playStartRecording() {}
  static void playStopRecording() {}
  static void playPreviewClick() {}
  static void playPreviewAlert() {}
  static void unlockAudio() => unlock();
}
