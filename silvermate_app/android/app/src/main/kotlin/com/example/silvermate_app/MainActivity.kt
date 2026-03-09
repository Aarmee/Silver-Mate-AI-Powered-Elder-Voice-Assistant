package com.example.silvermate_app

import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.silvermate/reminder_call"
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "showReminderCall" -> {
                        val medicineName = call.argument<String>("medicine_name") ?: ""
                        val elderName = call.argument<String>("elder_name") ?: ""
                        val elderId = call.argument<Int>("elder_id") ?: 0
                        val reminderId = call.argument<Int>("reminder_id") ?: 0
                        val time = call.argument<String>("time") ?: ""
                        val elderLanguage = call.argument<String>("elder_language") ?: "en"
                        
                        val intent = Intent(this, ReminderCallActivity::class.java).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                            putExtra("medicine_name", medicineName)
                            putExtra("elder_name", elderName)
                            putExtra("elder_id", elderId)
                            putExtra("reminder_id", reminderId)
                            putExtra("time", time)
                            putExtra("elder_language", elderLanguage)
                        }
                        
                        startActivity(intent)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}

