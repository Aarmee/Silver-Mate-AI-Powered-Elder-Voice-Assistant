package com.example.silvermate_app

import android.app.Activity
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.util.TypedValue
import android.view.Gravity
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView

/**
 * MedicineCallActivity
 * ─────────────────────
 * Native Android Activity shown on lock screen when alarm fires.
 * No Flutter dependency — pure Kotlin Views.
 *
 * Shows: medicine name, elder name, Accept / Later buttons.
 *
 * Accept → stops ringtone → stores payload in SharedPreferences
 *          → launches MainActivity → Flutter reads payload →
 *          → opens MedicineCallScreen for voice interaction
 *
 * Later  → stops ringtone → dismisses → closes
 */
class MedicineCallActivity : Activity() {

    private val payload  get() = intent?.getStringExtra(AlarmReceiver.EXTRA_PAYLOAD) ?: ""
    private val medicine get() = parseField("medicine_name") ?: "Medicine"
    private val elder    get() = parseField("elder_name")    ?: ""
    private val lang     get() = parseField("elder_language") ?: "hi"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Log.d(AlarmReceiver.TAG, "MedicineCallActivity.onCreate")

        // Show on lock screen + turn screen on
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }
        @Suppress("DEPRECATION")
        window.addFlags(
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
            WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON   or
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON   or
            WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD or
            WindowManager.LayoutParams.FLAG_FULLSCREEN
        )
        buildUI()
    }

    override fun onNewIntent(intent: Intent?) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() { /* Prevent back button dismissal */ }

    // ── Build the UI ──────────────────────────────────────────────────────────
    private fun buildUI() {
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity     = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#0D0B1A"))
            setPadding(dp(24), dp(56), dp(24), dp(56))
        }

        // Pulsing ring effect (static in native view)
        val ring = TextView(this).apply {
            text     = "💊"
            textSize = 80f
            gravity  = Gravity.CENTER
            setPadding(0, 0, 0, dp(8))
        }

        // Medicine name
        val medLabel = TextView(this).apply {
            text      = medicine
            textSize  = 28f
            setTextColor(Color.WHITE)
            gravity   = Gravity.CENTER
            typeface  = Typeface.DEFAULT_BOLD
            setPadding(0, dp(8), 0, dp(4))
        }

        // Elder name
        val elderLabel = TextView(this).apply {
            text      = elder
            textSize  = 17f
            setTextColor(Color.parseColor("#9C94C0"))
            gravity   = Gravity.CENTER
        }

        // Subtitle in elder's language
        val subtitle = TextView(this).apply {
            text      = getReminderText(lang)
            textSize  = 13f
            setTextColor(Color.parseColor("#5B5278"))
            gravity   = Gravity.CENTER
            setPadding(0, dp(6), 0, dp(48))
        }

        // Buttons
        val btnRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity     = Gravity.CENTER
        }
        val decline = makeBtn("❌", getLaterText(lang), Color.parseColor("#7F1D1D"))
        decline.setOnClickListener { later() }

        val gap = android.view.View(this).apply {
            layoutParams = LinearLayout.LayoutParams(dp(64), 1)
        }

        val accept = makeBtn("✅", getAcceptText(lang), Color.parseColor("#14532D"))
        accept.setOnClickListener { accept() }

        btnRow.addView(decline)
        btnRow.addView(gap)
        btnRow.addView(accept)

        root.addView(ring)
        root.addView(medLabel)
        root.addView(elderLabel)
        root.addView(subtitle)
        root.addView(btnRow)
        setContentView(root)
    }

    private fun makeBtn(emoji: String, label: String, bgColor: Int): LinearLayout {
        return LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity     = Gravity.CENTER
            val size    = dp(76)
            val circle  = TextView(this@MedicineCallActivity).apply {
                text       = emoji
                textSize   = 28f
                gravity    = Gravity.CENTER
                background = GradientDrawable().apply {
                    shape    = GradientDrawable.OVAL
                    setColor(bgColor)
                }
                layoutParams = LinearLayout.LayoutParams(size, size).apply {
                    bottomMargin = dp(10)
                }
            }
            val lbl = TextView(this@MedicineCallActivity).apply {
                text      = label
                textSize  = 14f
                setTextColor(Color.parseColor("#9C94C0"))
                gravity   = Gravity.CENTER
            }
            addView(circle)
            addView(lbl)
        }
    }

    // ── Accept: store payload → launch Flutter ────────────────────────────────
    private fun accept() {
        Log.d(AlarmReceiver.TAG, "ACCEPT tapped")
        AlarmReceiver.stopRingtone()

        // Store payload so Flutter main.dart can read it on resume
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        prefs.edit()
            .putString("flutter.pending_alarm_payload", payload)
            .apply()

        // Launch Flutter app
        startActivity(Intent(this, MainActivity::class.java).apply {
            putExtra(AlarmReceiver.EXTRA_PAYLOAD, payload)
            putExtra("from_alarm", true)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        })

        (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
            .cancel(AlarmReceiver.NOTIF_ID)
        finish()
    }

    // ── Later: dismiss alarm ──────────────────────────────────────────────────
    private fun later() {
        Log.d(AlarmReceiver.TAG, "LATER tapped")
        AlarmReceiver.stopRingtone()
        (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
            .cancel(AlarmReceiver.NOTIF_ID)
        finish()
    }

    // ── Language strings ──────────────────────────────────────────────────────
    private fun getReminderText(l: String) = when(l) {
        "hi" -> "दवाई का समय"; "mr" -> "औषधाची वेळ"
        "gu" -> "દવાનો સમય";  "ta" -> "மருந்து நேரம்"
        "te" -> "మందు సమయం"; "bn" -> "ওষুধের সময়"
        else -> "Medicine Reminder"
    }
    private fun getAcceptText(l: String) = when(l) {
        "hi" -> "स्वीकार"; "mr" -> "स्वीकार"; "gu" -> "સ્વીકાર"
        "ta" -> "ஏற்கவும்"; "te" -> "అంగీకరించు"; "bn" -> "গ্রহণ"
        else -> "Accept"
    }
    private fun getLaterText(l: String) = when(l) {
        "hi" -> "बाद में"; "mr" -> "नंतर"; "gu" -> "પછી"
        "ta" -> "பிறகு"; "te" -> "తర్వాత"; "bn" -> "পরে"
        else -> "Later"
    }

    private fun parseField(key: String): String? = try {
        org.json.JSONObject(payload).optString(key).takeIf { it.isNotEmpty() }
    } catch (e: Exception) { null }

    private fun dp(v: Int) = TypedValue.applyDimension(
        TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), resources.displayMetrics).toInt()
}
