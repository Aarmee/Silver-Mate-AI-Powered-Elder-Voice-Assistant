package com.example.silvermate_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import org.json.JSONObject

/**
 * BootReceiver — reschedules alarms after phone reboot.
 * Reads stored payloads from SharedPreferences and reschedules them.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED &&
            intent.action != "android.intent.action.QUICKBOOT_POWERON") return

        Log.d("SMBoot", "Phone rebooted — rescheduling alarms")

        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

        prefs.all.forEach { (key, value) ->
            if (key.startsWith("flutter.sm_alarm_payload_") && value is String) {
                try {
                    val data     = JSONObject(value)
                    val remId    = data.optInt("reminder_id", 0)
                    val fireH    = data.optInt("fire_hour", 0)
                    val fireM    = data.optInt("fire_minute", 0)
                    val daysStr  = data.optString("days", "1,2,3,4,5,6,7")
                    val days     = daysStr.split(",").mapNotNull { it.trim().toIntOrNull() }

                    val cal = java.util.Calendar.getInstance().apply {
                        set(java.util.Calendar.HOUR_OF_DAY, fireH)
                        set(java.util.Calendar.MINUTE,      fireM)
                        set(java.util.Calendar.SECOND,      0)
                        set(java.util.Calendar.MILLISECOND, 0)
                    }

                    // If time already passed today, schedule tomorrow
                    if (cal.timeInMillis < System.currentTimeMillis()) {
                        cal.add(java.util.Calendar.DAY_OF_YEAR, 1)
                    }

                    // Find next valid weekday (1=Mon..7=Sun)
                    fun calDow(): Int {
                        val d = cal.get(java.util.Calendar.DAY_OF_WEEK)
                        return if (d == java.util.Calendar.SUNDAY) 7 else d - 1
                    }
                    var tries = 0
                    while (!days.contains(calDow()) && tries++ < 8) {
                        cal.add(java.util.Calendar.DAY_OF_YEAR, 1)
                    }

                    // Schedule with correct signature: (context, alarmId, payload, fireAtMs)
                    NativeAlarmScheduler.schedule(
                        context,
                        remId,          // alarmId: Int
                        value,          // payload: String
                        cal.timeInMillis // fireAtMs: Long
                    )
                    Log.d("SMBoot", "Rescheduled reminder $remId at ${cal.time}")
                } catch (e: Exception) {
                    Log.e("SMBoot", "Failed to reschedule $key: ${e.message}")
                }
            }
        }
    }
}
