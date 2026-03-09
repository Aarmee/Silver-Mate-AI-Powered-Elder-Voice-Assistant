package com.example.silvermate_app

import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class ReminderCallActivity : FlutterActivity() {
    private val CHANNEL = "com.silvermate/reminder_call"
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Show over lock screen and turn screen on
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            )
        }
        
        // Keep screen on
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getReminderData" -> {
                        val data = mapOf(
                            "medicine_name" to intent.getStringExtra("medicine_name"),
                            "elder_name" to intent.getStringExtra("elder_name"),
                            "elder_id" to intent.getIntExtra("elder_id", 0),
                            "reminder_id" to intent.getIntExtra("reminder_id", 0),
                            "time" to intent.getStringExtra("time"),
                            "elder_language" to intent.getStringExtra("elder_language")
                        )
                        result.success(data)
                    }
                    "closeCall" -> {
                        finish()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
    
    override fun getDartEntrypointFunctionName(): String {
        return "reminderCallMain"
    }
}
