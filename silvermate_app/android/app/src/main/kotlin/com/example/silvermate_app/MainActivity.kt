package com.example.silvermate_app

import android.app.AlarmManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.util.Log
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        const val ALARM_CHANNEL = "com.example.silvermate_app/alarm"
        const val TAG           = "SMMain"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        applyLockScreenFlags()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ALARM_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {

                    // Flutter → schedule an alarm at exact epoch ms
                    "scheduleAlarm" -> {
                        try {
                            val payload   = call.argument<String>("payload")    ?: ""
                            val alarmId   = call.argument<Int>("alarmId")       ?: 0
                            val fireEpoch = call.argument<Long>("fireEpochMs")  ?: 0L
                            NativeAlarmScheduler.schedule(this, alarmId, payload, fireEpoch)
                            Log.d(TAG, "Alarm scheduled: id=$alarmId")
                            result.success(true)
                        } catch (e: Exception) {
                            Log.e(TAG, "scheduleAlarm failed: ${e.message}")
                            result.error("ALARM_ERROR", e.message, null)
                        }
                    }

                    // Flutter → cancel a specific alarm
                    "cancelAlarm" -> {
                        try {
                            val alarmId = call.argument<Int>("alarmId") ?: 0
                            NativeAlarmScheduler.cancel(this, alarmId)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("CANCEL_ERROR", e.message, null)
                        }
                    }

                    // Flutter → stop the ringtone (called when MedicineCallScreen opens)
                    "stopRingtone" -> {
                        AlarmReceiver.stopRingtone()
                        result.success(true)
                    }

                    // Flutter → play system alarm ringtone (called by ReminderCallScreen)
                    "playRingtone" -> {
                        try {
                            val am = getSystemService(android.content.Context.AUDIO_SERVICE)
                                as android.media.AudioManager
                            am.setStreamVolume(
                                android.media.AudioManager.STREAM_ALARM,
                                am.getStreamMaxVolume(android.media.AudioManager.STREAM_ALARM), 0)
                            val uri = android.media.RingtoneManager.getDefaultUri(
                                android.media.RingtoneManager.TYPE_ALARM)
                                ?: android.media.RingtoneManager.getDefaultUri(
                                    android.media.RingtoneManager.TYPE_RINGTONE)
                            val r = android.media.RingtoneManager.getRingtone(this, uri)
                            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.P) {
                                r.isLooping = true
                            }
                            r.play()
                            AlarmReceiver.ringtone = r
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("RINGTONE_ERROR", e.message, null)
                        }
                    }

                    // Flutter → play ringtone only if not already playing
                    "playRingtoneIfNotPlaying" -> {
                        try {
                            val alreadyPlaying = AlarmReceiver.ringtone?.isPlaying == true
                            if (!alreadyPlaying) {
                                val am = getSystemService(android.content.Context.AUDIO_SERVICE)
                                    as android.media.AudioManager
                                am.setStreamVolume(
                                    android.media.AudioManager.STREAM_ALARM,
                                    am.getStreamMaxVolume(android.media.AudioManager.STREAM_ALARM), 0)
                                val uri = android.media.RingtoneManager.getDefaultUri(
                                    android.media.RingtoneManager.TYPE_ALARM)
                                    ?: android.media.RingtoneManager.getDefaultUri(
                                        android.media.RingtoneManager.TYPE_RINGTONE)
                                val r = android.media.RingtoneManager.getRingtone(this, uri)
                                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.P) {
                                    r.isLooping = true
                                }
                                r.play()
                                AlarmReceiver.ringtone = r
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("RINGTONE_ERROR", e.message, null)
                        }
                    }

                    // Flutter → check if there's a pending alarm payload to handle
                    "getPendingAlarmPayload" -> {
                        val prefs   = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                        val payload = prefs.getString("flutter.pending_alarm_payload", null)
                        if (!payload.isNullOrEmpty()) {
                            prefs.edit().remove("flutter.pending_alarm_payload").apply()
                            result.success(payload)
                        } else {
                            result.success(null)
                        }
                    }

                    // Flutter → request exact alarm + battery optimization permissions
                    "requestAlarmPermissions" -> {
                        requestAlarmPermissions()
                        result.success(true)
                    }

                    // Flutter → cancel alarm notification (called when ReminderCallScreen opens)
                    "cancelAlarmNotification" -> {
                        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                        nm.cancel(AlarmReceiver.NOTIF_ID)
                        nm.cancel(AlarmForegroundService.NOTIF_ID)
                        AlarmReceiver.stopRingtone()
                        result.success(true)
                    }

                    // Flutter → open app notification settings (for lock screen + priority)
                    "openNotificationSettings" -> {
                        try {
                            val intent = Intent().apply {
                                action = Settings.ACTION_APP_NOTIFICATION_SETTINGS
                                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                                flags = Intent.FLAG_ACTIVITY_NEW_TASK
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            // Fallback to general app settings
                            try {
                                startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                    data = Uri.parse("package:$packageName")
                                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                                })
                                result.success(true)
                            } catch (e2: Exception) {
                                result.error("SETTINGS_ERROR", e2.message, null)
                            }
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun applyLockScreenFlags() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }
        @Suppress("DEPRECATION")
        window.addFlags(
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
            WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON   or
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON   or
            WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD
        )
    }

    // Request exact alarm + battery optimization permissions
    // Shows system dialogs — user must grant once, never asked again after
    private fun requestAlarmPermissions() {
        // 1. SCHEDULE_EXACT_ALARM — Android 12+ only
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            if (!am.canScheduleExactAlarms()) {
                Log.d(TAG, "Requesting SCHEDULE_EXACT_ALARM permission")
                try {
                    startActivity(Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                        data = Uri.parse("package:$packageName")
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    })
                } catch (e: Exception) {
                    Log.w(TAG, "Could not open exact alarm settings: ${e.message}")
                }
                return
            }
        }

        // 2. Battery optimization
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        if (!pm.isIgnoringBatteryOptimizations(packageName)) {
            Log.d(TAG, "Requesting battery optimization exemption")
            try {
                startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                    data = Uri.parse("package:$packageName")
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                })
            } catch (e: Exception) {
                Log.w(TAG, "Could not open battery settings: ${e.message}")
            }
        }

        // 3. Notification permission — Android 13+
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS)
                != android.content.pm.PackageManager.PERMISSION_GRANTED) {
                requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), 1001)
            }
        }
    }
}
