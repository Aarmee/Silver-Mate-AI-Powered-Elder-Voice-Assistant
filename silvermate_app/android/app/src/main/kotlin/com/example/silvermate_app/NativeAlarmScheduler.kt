package com.example.silvermate_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

/**
 * NativeAlarmScheduler
 * ─────────────────────
 * Wraps Android's AlarmManager to schedule exact alarms.
 * Uses setExactAndAllowWhileIdle() — fires even in Doze mode.
 * Called from MainActivity via MethodChannel from Dart.
 */
object NativeAlarmScheduler {
    const val TAG = "SMScheduler"

    fun schedule(context: Context, alarmId: Int, payload: String, fireAtMs: Long) {
        val intent = Intent(context, AlarmReceiver::class.java).apply {
            putExtra(AlarmReceiver.EXTRA_PAYLOAD, payload)
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S)
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        else PendingIntent.FLAG_UPDATE_CURRENT

        val pi = PendingIntent.getBroadcast(context, alarmId, intent, flags)
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        when {
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> {
                if (am.canScheduleExactAlarms()) {
                    am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, fireAtMs, pi)
                    Log.d(TAG, "Exact alarm set: id=$alarmId at ${java.util.Date(fireAtMs)}")
                } else {
                    am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, fireAtMs, pi)
                    Log.w(TAG, "Inexact alarm (no SCHEDULE_EXACT_ALARM permission)")
                }
            }
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.M -> {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, fireAtMs, pi)
                Log.d(TAG, "Exact alarm set (M+): id=$alarmId")
            }
            else -> {
                am.setExact(AlarmManager.RTC_WAKEUP, fireAtMs, pi)
                Log.d(TAG, "Exact alarm set (legacy): id=$alarmId")
            }
        }
    }

    fun cancel(context: Context, alarmId: Int) {
        val intent = Intent(context, AlarmReceiver::class.java)
        val flags  = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S)
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        else PendingIntent.FLAG_UPDATE_CURRENT
        val pi = PendingIntent.getBroadcast(context, alarmId, intent, flags)
        (context.getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(pi)
        Log.d(TAG, "Alarm cancelled: id=$alarmId")
    }
}
