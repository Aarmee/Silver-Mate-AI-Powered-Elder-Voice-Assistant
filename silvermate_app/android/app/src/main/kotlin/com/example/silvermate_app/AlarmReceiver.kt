package com.example.silvermate_app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.RingtoneManager
import android.os.Build
import android.os.PowerManager
import android.util.Log
import androidx.core.app.NotificationCompat

/**
 * AlarmReceiver — called by Android AlarmManager at exact scheduled time.
 * Works even when app is killed / phone is locked.
 *
 * What it does:
 *   1. Acquires wake lock (turns screen on)
 *   2. Plays alarm ringtone at max volume
 *   3. Shows a full-screen notification that launches MedicineCallActivity
 *   4. Also directly starts MedicineCallActivity (works when app is in background)
 */
class AlarmReceiver : BroadcastReceiver() {

    companion object {
        const val TAG           = "SMAlarm"
        const val CHANNEL_ID    = "sm_medicine_alarm"
        const val EXTRA_PAYLOAD = "sm_payload"
        const val NOTIF_ID      = 7001

        // Kept alive for dismiss action
        var ringtone: android.media.Ringtone? = null
        var wakeLock: PowerManager.WakeLock?  = null

        fun stopRingtone() {
            try { ringtone?.stop(); ringtone = null } catch (e: Exception) { }
            try { wakeLock?.release(); wakeLock = null } catch (e: Exception) { }
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        val payload = intent.getStringExtra(EXTRA_PAYLOAD) ?: ""
        Log.d(TAG, "⏰ ALARM FIRED! payload=$payload")

        val medicine = parseField(payload, "medicine_name") ?: "Medicine"
        val elder    = parseField(payload, "elder_name")    ?: ""
        val lang     = parseField(payload, "elder_language") ?: "hi"

        // 1. Wake screen
        wakeScreen(context)

        // 2. Play ringtone at max alarm volume
        playRingtone(context)

        // 3. Create notification channel
        createChannel(context)

        // 4. Intent to open full-screen call UI
        val callIntent = Intent(context, MedicineCallActivity::class.java).apply {
            putExtra(EXTRA_PAYLOAD, payload)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S)
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        else PendingIntent.FLAG_UPDATE_CURRENT

        val callPending = PendingIntent.getActivity(context, NOTIF_ID, callIntent, flags)

        // Dismiss intent
        val dismissPending = PendingIntent.getBroadcast(
            context, NOTIF_ID + 1,
            Intent(context, AlarmDismissReceiver::class.java),
            flags)

        // 5. Show full-screen notification
        val title = getTitle(lang)
        val body  = if (elder.isNotEmpty()) getBody(lang, elder, medicine)
                    else medicine

        val notif = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setFullScreenIntent(callPending, true)  // KEY: launches MedicineCallActivity on lock screen
            .setContentIntent(callPending)
            .setOngoing(true)           // Can't be swiped away — elder must respond
            .setAutoCancel(false)
            .addAction(0, "✅ Accept", callPending)
            .addAction(0, "❌ Dismiss", dismissPending)
            .build()

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(NOTIF_ID, notif)

        // 6. Start activity directly — works when app is open/foreground
        // When app is killed/background, Android 10+ blocks this — that's OK,
        // the full-screen notification above handles the lock screen case
        try {
            context.startActivity(callIntent)
            Log.d(TAG, "✅ MedicineCallActivity started directly")
        } catch (e: Exception) {
            Log.d(TAG, "Direct start blocked by Android (expected in background): ${e.message}")
            // Full-screen notification will handle it — no action needed
        }
    }

    private fun wakeScreen(context: Context) {
        try {
            val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock?.release()
            @Suppress("DEPRECATION")
            wakeLock = pm.newWakeLock(
                PowerManager.SCREEN_BRIGHT_WAKE_LOCK or
                PowerManager.ACQUIRE_CAUSES_WAKEUP   or
                PowerManager.ON_AFTER_RELEASE,
                "SilverMate:AlarmWake"
            )
            wakeLock?.acquire(120_000L) // 2 min max
            Log.d(TAG, "✅ WakeLock acquired")
        } catch (e: Exception) {
            Log.e(TAG, "WakeLock failed: ${e.message}")
        }
    }

    private fun playRingtone(context: Context) {
        try {
            ringtone?.stop()
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
            val r = RingtoneManager.getRingtone(context, uri) ?: return
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                r.isLooping = true
                r.audioAttributes = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            }
            // Set stream volume to max
            val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            am.setStreamVolume(AudioManager.STREAM_ALARM,
                am.getStreamMaxVolume(AudioManager.STREAM_ALARM), 0)
            r.play()
            ringtone = r
            Log.d(TAG, "✅ Ringtone playing")
        } catch (e: Exception) {
            Log.e(TAG, "Ringtone failed: ${e.message}")
        }
    }

    private fun createChannel(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(CHANNEL_ID, "Medicine Alarms",
                NotificationManager.IMPORTANCE_HIGH).apply {
                description          = "Medicine reminder alarms"
                setBypassDnd(true)
                lockscreenVisibility = NotificationCompat.VISIBILITY_PUBLIC
                enableVibration(true)
                enableLights(true)
                setSound(null, null)  // Ringtone plays separately via RingtoneManager
            }
            (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
                .createNotificationChannel(ch)
        }
    }

    private fun getTitle(lang: String) = when(lang) {
        "hi" -> "💊 दवाई लेने का समय"
        "mr" -> "💊 औषध घेण्याची वेळ"
        "gu" -> "💊 દવા લેવાનો સમય"
        "ta" -> "💊 மருந்து நேரம்"
        "te" -> "💊 మందు సమయం"
        "bn" -> "💊 ওষুধের সময়"
        else -> "💊 Medicine Time"
    }

    private fun getBody(lang: String, name: String, medicine: String) = when(lang) {
        "hi" -> "$name जी, $medicine लेने का समय"
        "mr" -> "$name, $medicine घेण्याची वेळ"
        "gu" -> "$name, $medicine લેવાનો સમય"
        "ta" -> "$name, $medicine நேரம்"
        "te" -> "$name, $medicine సమయం"
        "bn" -> "$name, $medicine সময়"
        else -> "$name, time for $medicine"
    }

    private fun parseField(json: String, key: String): String? = try {
        org.json.JSONObject(json).optString(key).takeIf { it.isNotEmpty() }
    } catch (e: Exception) { null }
}
