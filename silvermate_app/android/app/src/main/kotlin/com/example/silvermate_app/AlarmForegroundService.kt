package com.example.silvermate_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat

/**
 * AlarmForegroundService
 * ───────────────────────
 * Runs as a foreground service when alarm fires.
 * Android CANNOT kill foreground services — this bypasses Vivo/Xiaomi battery killers.
 *
 * Flow:
 *   AlarmReceiver → startForegroundService(AlarmForegroundService)
 *   → shows persistent notification + starts MedicineCallActivity
 *   → MedicineCallActivity shows on lock screen
 *   → Elder taps Accept/Later → service stops
 */
class AlarmForegroundService : Service() {

    companion object {
        const val TAG        = "SMFgService"
        const val CHANNEL_ID = "sm_alarm_fg"
        const val NOTIF_ID   = 7002
        const val ACTION_STOP = "com.example.silvermate_app.STOP_ALARM"

        fun start(context: Context, payload: String) {
            val intent = Intent(context, AlarmForegroundService::class.java).apply {
                putExtra(AlarmReceiver.EXTRA_PAYLOAD, payload)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
            Log.d(TAG, "AlarmForegroundService started")
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, AlarmForegroundService::class.java))
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        createChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopSelf()
            return START_NOT_STICKY
        }

        val payload  = intent?.getStringExtra(AlarmReceiver.EXTRA_PAYLOAD) ?: ""
        val medicine = parseField(payload, "medicine_name") ?: "Medicine"
        val elder    = parseField(payload, "elder_name")    ?: ""
        val lang     = parseField(payload, "elder_language") ?: "hi"

        Log.d(TAG, "Foreground service started for: $medicine")

        // Build foreground notification (required to keep service alive)
        val stopIntent = PendingIntent.getService(
            this, 0,
            Intent(this, AlarmForegroundService::class.java).apply { action = ACTION_STOP },
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S)
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            else PendingIntent.FLAG_UPDATE_CURRENT
        )

        val callIntent = Intent(this, MedicineCallActivity::class.java).apply {
            putExtra(AlarmReceiver.EXTRA_PAYLOAD, payload)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val callPending = PendingIntent.getActivity(
            this, 1, callIntent,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S)
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            else PendingIntent.FLAG_UPDATE_CURRENT
        )

        val title = when(lang) {
            "hi" -> "💊 दवाई लेने का समय"
            "gu" -> "💊 દવા લેવાનો સમય"
            "mr" -> "💊 औषध घेण्याची वेळ"
            "ta" -> "💊 மருந்து நேரம்"
            "te" -> "💊 మందు సమయం"
            "bn" -> "💊 ওষুধের সময়"
            else -> "💊 Medicine Time"
        }
        val body = if (elder.isNotEmpty()) "$elder — $medicine" else medicine

        val notif = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setFullScreenIntent(callPending, true)  // THIS triggers MedicineCallActivity on lock screen
            .setContentIntent(callPending)
            .addAction(0, "Open", callPending)
            .addAction(0, "Dismiss", stopIntent)
            .build()

        startForeground(NOTIF_ID, notif)
        // fullScreenIntent in the notification will launch MedicineCallActivity automatically
        Log.d(TAG, "✅ Foreground notification posted with fullScreenIntent")

        // Auto-stop after 3 minutes if elder doesn't respond
        android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
            AlarmReceiver.stopRingtone()
            stopSelf()
        }, 3 * 60 * 1000L)

        return START_NOT_STICKY
    }

    override fun onDestroy() {
        super.onDestroy()
        Log.d(TAG, "AlarmForegroundService stopped")
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(
                CHANNEL_ID, "Alarm Service",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                setBypassDnd(true)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                enableVibration(true)
                enableLights(true)
            }
            (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
                .createNotificationChannel(ch)
        }
    }

    private fun parseField(json: String, key: String): String? = try {
        org.json.JSONObject(json).optString(key).takeIf { it.isNotEmpty() }
    } catch (e: Exception) { null }
}
