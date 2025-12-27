package com.example.remote_surgery_demo

import android.media.AudioManager
import android.media.ToneGenerator
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.example.remote_surgery_demo/sound"
    private val toneGenerator = ToneGenerator(AudioManager.STREAM_ALARM, 100)

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "playClick" -> {
                    toneGenerator.startTone(ToneGenerator.TONE_PROP_BEEP, 50)
                    result.success(null)
                }
                "playAlert" -> {
                    toneGenerator.startTone(ToneGenerator.TONE_CDMA_ALERT_CALL_GUARD, 200)
                    result.success(null)
                }
                "playEmergency" -> {
                    toneGenerator.startTone(ToneGenerator.TONE_CDMA_EMERGENCY_RINGBACK, 500)
                    result.success(null)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    override fun onDestroy() {
        toneGenerator.release()
        super.onDestroy()
    }
}
