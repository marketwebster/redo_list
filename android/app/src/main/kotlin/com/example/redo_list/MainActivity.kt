package com.example.redo_list

import android.content.Context
import android.media.AudioManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "app.channel.sound"
    private lateinit var audioManager: AudioManager

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler {
            call, result ->
            when (call.method) {
                "playTapSound" -> {
                    playSystemSound()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun playSystemSound() {
        try {
            audioManager.playSoundEffect(android.view.SoundEffectConstants.CLICK)
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }
}
