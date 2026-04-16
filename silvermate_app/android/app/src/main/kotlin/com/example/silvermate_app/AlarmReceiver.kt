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
 * AlarmReceiver — fires at exact scheduled time.
 *
 * Flow:
 *   1. Wake screen + play ringtone (loops until stopped)
 *   2. Launch MedicineCallActivity directly on lock screen
 *   3. Show full-screen notification as backup (if direct launch blocked)
 *   4. MedicineCallActivity: elder taps Accept → stores payload → opens Flutter
 *   5. Flutter SplashScreen reads payload → opens ReminderCallScreen
 *   6. Elder taps Yes/No → log saved → screen closes
 */
class AlarmReceiver : BroadcastReceiver() {

    companion object {
        const val TAG           = "SMAlarm"
        const val CHANNEL_ID    = "sm_medicine_alarm"
        const val EXTRA_PAYLOAD = "sm_payload"
        const val NOTIF_ID      = 7001

        var ringtone: android.media.Ringtone? = null
        var wakeLock: PowerManager.WakeLock?  = null

        fun stopRingtone() {
            try { ringtone?.stop(); ringtone = null } catch (_: Exception) {}
            try { wakeLock?.release(); wakeLock = null } catch (_: Exception) {}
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

        // 2. Play looping ringtone at max alarm volume
        playRingtone(context)

        // 3. Create notification channel
        createChannel(context)

        // 4. Intent to MedicineCallActivity (shows on lock screen without opening app)
        val callIntent = Intent(context, MedicineCallActivity::class.java).apply {
            putExtra(EXTRA_PAYLOAD, payload)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or
                     Intent.FLAG_ACTIVITY_CLEAR_TOP or
                     Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }

        val piFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S)
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        else PendingIntent.FLAG_UPDATE_CURRENT

        val callPending   = PendingIntent.getActivity(context, NOTIF_ID, callIntent, piFlags)
        val dismissPending = PendingIntent.getBroadcast(
            context, NOTIF_ID + 1,
            Intent(context, AlarmDismissReceiver::class.java), piFlags)

        // 5. Full-screen notification — auto-shows MedicineCallActivity on lock screen
        val title = getTitle(lang)
        val body  = if (elder.isNotEmpty()) getBody(lang, elder, medicine) else medicine

        val notif = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setFullScreenIntent(callPending, true)  // auto-launches on lock screen
            .setContentIntent(callPending)
            .setOngoing(true)
            .setAutoCancel(false)
            .addAction(0, "✅ Open", callPending)
            .addAction(0, "❌ Dismiss", dismissPending)
            .build()

        (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
            .notify(NOTIF_ID, notif)

        // 6. Also try direct launch (works when app is in foreground/background)
        try {
            context.startActivity(callIntent)
            Log.d(TAG, "✅ MedicineCallActivity started directly")
        } catch (e: Exception) {
            Log.d(TAG, "Direct start blocked — fullScreenIntent handles it: ${e.message}")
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
            wakeLock?.acquire(120_000L)
            Log.d(TAG, "✅ WakeLock acquired")
        } catch (e: Exception) { Log.e(TAG, "WakeLock failed: ${e.message}") }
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
            val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            am.setStreamVolume(AudioManager.STREAM_ALARM,
                am.getStreamMaxVolume(AudioManager.STREAM_ALARM), 0)
            r.play()
            ringtone = r
            Log.d(TAG, "✅ Ringtone playing")
        } catch (e: Exception) { Log.e(TAG, "Ringtone failed: ${e.message}") }
    }

    private fun createChannel(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.deleteNotificationChannel(CHANNEL_ID)
            val ch = NotificationChannel(CHANNEL_ID, "Medicine Alarms",
                NotificationManager.IMPORTANCE_HIGH).apply {
                description          = "Medicine reminder alarms"
                setBypassDnd(true)
                lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
                enableVibration(true)
                enableLights(true)
                setSound(null, null)
            }
            nm.createNotificationChannel(ch)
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
    } catch (_: Exception) { null }
}
