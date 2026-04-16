package com.example.silvermate_app

import android.app.Activity
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.graphics.*
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.util.Log
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.animation.AlphaAnimation
import android.view.animation.Animation
import android.view.animation.ScaleAnimation
import android.widget.*
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.util.Locale

class MedicineCallActivity : Activity() {

    private val payload  get() = intent?.getStringExtra(AlarmReceiver.EXTRA_PAYLOAD) ?: ""
    private val medicine get() = parseField("medicine_name") ?: "Medicine"
    private val elder    get() = parseField("elder_name")    ?: ""
    private val lang     get() = parseField("elder_language") ?: "hi"
    private val elderId  get() = parseFieldInt("elder_id")   ?: 0
    private val remId    get() = parseFieldInt("reminder_id") ?: 0
    private val baseUrl: String get() {
        val p = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        return p.getString("flutter.sm_base_url", "") ?: ""
    }

    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var done = false
    private val handler = Handler(Looper.getMainLooper())

    // Views switched between ringing and answer states
    private lateinit var ringLayout:   LinearLayout
    private lateinit var answerLayout: LinearLayout
    private lateinit var statusTv:     TextView
    private lateinit var speakerTv:    TextView
    private lateinit var answerBtns:   LinearLayout

    private val ttsLocale get() = when(lang) {
        "hi" -> Locale("hi","IN"); "mr" -> Locale("mr","IN")
        "gu" -> Locale("gu","IN"); "ta" -> Locale("ta","IN")
        "te" -> Locale("te","IN"); "bn" -> Locale("bn","IN")
        else -> Locale("en","IN")
    }

    private val question get() = when(lang) {
        "hi" -> "$elder जी, $medicine लेने का समय है। क्या आपने दवाई ली?"
        "mr" -> "$elder, $medicine घेण्याची वेळ. तुम्ही घेतले का?"
        "gu" -> "$elder, $medicine લેવાનો સમય. શું તમે લીધી?"
        "ta" -> "$elder, $medicine நேரம். மருந்து சாப்பிட்டீர்களா?"
        "te" -> "$elder, $medicine సమయం. మందు తీసుకున్నారా?"
        "bn" -> "$elder, $medicine সময়। ওষুধ খেয়েছেন?"
        else -> "$elder, time for $medicine. Have you taken it?"
    }
    private val takenMsg get() = when(lang) {
        "hi" -> "शाबाश $elder जी! दवाई लेने के लिए बहुत अच्छे!"
        "mr" -> "शाबास $elder! औषध घेतल्याबद्दल खूप छान!"
        "gu" -> "ઘણું સારું $elder! દવા લીધા બદ્દલ અભિનંદન!"
        "ta" -> "மிகவும் நல்லது $elder! மருந்து சாப்பிட்டதற்கு நன்றி!"
        "te" -> "చాలా మంచిది $elder! మందు తీసుకున్నందుకు అభినందనలు!"
        "bn" -> "খুব ভালো $elder! ওষুধ খেয়েছেন বলে ধন্যবাদ!"
        else -> "Well done $elder! Great job taking your medicine!"
    }
    private val missedMsg get() = when(lang) {
        "hi" -> "ठीक है $elder जी। 5 मिनट बाद फिर याद दिलाऊंगी।"
        "mr" -> "ठीक आहे $elder. 5 मिनिटांनी पुन्हा आठवण करून देईन."
        "gu" -> "ઠીક છે $elder. 5 મિનિટ પછી ફરીથી યાદ કરાવીશ."
        "ta" -> "சரி $elder. 5 நிமிடத்தில் மீண்டும் நினைவூட்டுவேன்."
        "te" -> "సరే $elder. 5 నిమిషాల్లో మళ్ళీ గుర్తు చేస్తాను."
        "bn" -> "ঠিক আছে $elder। 5 মিনিট পরে আবার মনে করিয়ে দেব।"
        else -> "Okay $elder. I'll remind you again in 5 minutes."
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true); setTurnScreenOn(true)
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
        initTts()
    }

    private fun buildUI() {
        // Root: dark gradient background
        val root = FrameLayout(this)
        root.setBackgroundColor(Color.parseColor("#0A0714"))

        // ── RINGING LAYOUT ────────────────────────────────────────────────────
        ringLayout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity     = Gravity.CENTER_HORIZONTAL
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT)
        }

        ringLayout.addView(vSpace(64))

        // "MEDICINE REMINDER" label
        ringLayout.addView(tv("MEDICINE REMINDER", 11f, "#B57BFF", Typeface.DEFAULT_BOLD))
        ringLayout.addView(vSpace(8))

        // Medicine name (large — like caller name)
        ringLayout.addView(tv(medicine, 32f, "#FFFFFF", Typeface.DEFAULT_BOLD))
        ringLayout.addView(vSpace(4))

        // Elder name
        if (elder.isNotEmpty()) ringLayout.addView(tv(elder, 16f, "#9C94C0"))
        ringLayout.addView(vSpace(44))

        // Ripple avatar
        val avatarFrame = FrameLayout(this).apply {
            layoutParams = LinearLayout.LayoutParams(dp(220), dp(220)).apply {
                gravity = Gravity.CENTER_HORIZONTAL
            }
        }
        avatarFrame.addView(ripple(220, 0.06f, 0))
        avatarFrame.addView(ripple(178, 0.12f, 300))
        avatarFrame.addView(ripple(140, 0.20f, 600))

        val initials = if (elder.isNotEmpty()) elder[0].uppercaseChar().toString() else "💊"
        val avatarSize = dp(110)
        avatarFrame.addView(TextView(this).apply {
            text = initials; textSize = 46f; setTextColor(Color.WHITE)
            gravity = Gravity.CENTER; typeface = Typeface.DEFAULT_BOLD
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                colors = intArrayOf(Color.parseColor("#9B4DCA"), Color.parseColor("#5B1A9E"))
            }
            layoutParams = FrameLayout.LayoutParams(avatarSize, avatarSize, Gravity.CENTER)
        })
        ringLayout.addView(avatarFrame)
        ringLayout.addView(vSpace(28))

        // Pulsing "Ringing..." text
        val ringingTv = tv("● Ringing...", 14f, "#B57BFF")
        ringingTv.startAnimation(AlphaAnimation(0.3f, 1.0f).apply {
            duration = 800; repeatCount = Animation.INFINITE; repeatMode = Animation.REVERSE
        })
        ringLayout.addView(ringingTv)

        // Push buttons to bottom
        ringLayout.addView(View(this).apply {
            layoutParams = LinearLayout.LayoutParams(1, 0, 1f)
        })

        // Accept / Decline buttons
        val btnRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity     = Gravity.CENTER
            setPadding(0, 0, 0, dp(60))
        }
        val declineBtn = callBtn("✕", "Decline", Color.parseColor("#EF4444"))
        declineBtn.setOnClickListener { handleDecline() }
        val acceptBtn  = callBtn("✓", "Accept",  Color.parseColor("#10B981"))
        acceptBtn.setOnClickListener  { handleAccept() }
        btnRow.addView(declineBtn); btnRow.addView(hSpace(100)); btnRow.addView(acceptBtn)
        ringLayout.addView(btnRow)

        // ── ANSWER LAYOUT ─────────────────────────────────────────────────────
        answerLayout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity     = Gravity.CENTER_HORIZONTAL
            visibility  = View.GONE
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT)
            setPadding(dp(20), dp(40), dp(20), dp(40))
        }

        answerLayout.addView(tv(medicine, 20f, "#B57BFF", Typeface.DEFAULT_BOLD))
        answerLayout.addView(vSpace(28))

        speakerTv = TextView(this).apply {
            text = "🔊"; textSize = 64f; gravity = Gravity.CENTER
        }
        answerLayout.addView(speakerTv)
        answerLayout.addView(vSpace(20))

        statusTv = TextView(this).apply {
            text = question; textSize = 18f
            setTextColor(Color.WHITE); gravity = Gravity.CENTER
        }
        answerLayout.addView(statusTv)
        answerLayout.addView(vSpace(40))

        // Yes / No buttons — hidden until TTS finishes
        answerBtns = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity     = Gravity.CENTER
            visibility  = View.INVISIBLE
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT)
        }
        val yesBtn = answerBtn("✅", getYesLabel(), Color.parseColor("#059669"))
        yesBtn.setOnClickListener { handleTaken() }
        val noBtn  = answerBtn("⏰", getNoLabel(),  Color.parseColor("#D97706"))
        noBtn.setOnClickListener  { handleNotYet() }
        answerBtns.addView(yesBtn); answerBtns.addView(hSpace(12)); answerBtns.addView(noBtn)
        answerLayout.addView(answerBtns)

        root.addView(ringLayout)
        root.addView(answerLayout)
        setContentView(root)
    }

    private fun initTts() {
        tts = TextToSpeech(this) { status ->
            if (status == TextToSpeech.SUCCESS) {
                tts?.language = ttsLocale
                tts?.setSpeechRate(0.85f)
                ttsReady = true
                Log.d(AlarmReceiver.TAG, "✅ TTS ready")
            }
        }
    }

    private fun handleDecline() {
        if (done) return; done = true
        AlarmReceiver.stopRingtone(); cancelNotification()
        logAdherence("missed"); scheduleRetry(5); finish()
    }

    private fun handleAccept() {
        if (done) return
        AlarmReceiver.stopRingtone()
        // Switch views
        ringLayout.visibility  = View.GONE
        answerLayout.visibility = View.VISIBLE
        // Speak question after short delay (TTS needs time to init)
        handler.postDelayed({ speakQuestion() }, 600)
    }

    private fun speakQuestion() {
        if (!ttsReady) { handler.postDelayed({ speakQuestion() }, 400); return }
        statusTv.text = question; speakerTv.text = "🔊"
        tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(id: String?) {}
            override fun onDone(id: String?) {
                handler.post {
                    if (!done) {
                        speakerTv.text = "🎤"
                        statusTv.text  = getListenHint()
                        // Show buttons now
                        answerBtns.visibility = View.VISIBLE
                    }
                }
            }
            override fun onError(id: String?) {
                handler.post {
                    if (!done) answerBtns.visibility = View.VISIBLE
                }
            }
        })
        tts?.speak(question, TextToSpeech.QUEUE_FLUSH, null, "q")
    }

    private fun handleTaken() {
        if (done) return; done = true
        cancelNotification(); logAdherence("taken")
        speakerTv.text = "✅"; statusTv.text = takenMsg
        answerBtns.visibility = View.GONE
        speakAndClose(takenMsg)
    }

    private fun handleNotYet() {
        if (done) return; done = true
        cancelNotification(); logAdherence("missed"); scheduleRetry(5)
        speakerTv.text = "⏰"; statusTv.text = missedMsg
        answerBtns.visibility = View.GONE
        speakAndClose(missedMsg)
    }

    private fun speakAndClose(text: String) {
        if (ttsReady) {
            tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                override fun onStart(id: String?) {}
                override fun onDone(id: String?)  { handler.postDelayed({ finish() }, 600) }
                override fun onError(id: String?) { handler.postDelayed({ finish() }, 600) }
            })
            tts?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "close")
        } else { handler.postDelayed({ finish() }, 2500) }
    }

    private fun logAdherence(status: String) {
        val url = baseUrl; if (url.isEmpty() || elderId == 0) return
        Thread {
            try {
                val conn = URL("$url/api/adherence/log").openConnection() as HttpURLConnection
                conn.requestMethod = "POST"
                conn.setRequestProperty("Content-Type", "application/json")
                conn.doOutput = true; conn.connectTimeout = 8000; conn.readTimeout = 8000
                conn.outputStream.write(
                    """{"elder_id":$elderId,"reminder_id":$remId,"status":"$status","response_method":"button"}""".toByteArray())
                Log.d(AlarmReceiver.TAG, "✅ Logged $status HTTP ${conn.responseCode}")
                conn.disconnect()
            } catch (e: Exception) { Log.e(AlarmReceiver.TAG, "Log failed: ${e.message}") }
        }.start()
    }

    private fun scheduleRetry(minutes: Int) {
        try {
            NativeAlarmScheduler.schedule(this, remId + 10000,
                payload, System.currentTimeMillis() + minutes * 60_000L)
            Log.d(AlarmReceiver.TAG, "⏰ Retry in $minutes min")
        } catch (e: Exception) { Log.e(AlarmReceiver.TAG, "Retry failed: ${e.message}") }
    }

    private fun cancelNotification() {
        (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
            .cancel(AlarmReceiver.NOTIF_ID)
    }

    // ── UI helpers ────────────────────────────────────────────────────────────
    private fun ripple(sizeDp: Int, alpha: Float, delayMs: Long): View {
        val size = dp(sizeDp)
        return View(this).apply {
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.argb((alpha * 255).toInt(), 124, 58, 237))
            }
            layoutParams = FrameLayout.LayoutParams(size, size, Gravity.CENTER)
            startAnimation(ScaleAnimation(0.85f, 1.15f, 0.85f, 1.15f,
                Animation.RELATIVE_TO_SELF, 0.5f, Animation.RELATIVE_TO_SELF, 0.5f).apply {
                duration = 1400; repeatCount = Animation.INFINITE
                repeatMode = Animation.REVERSE; startOffset = delayMs
            })
        }
    }

    private fun callBtn(symbol: String, label: String, color: Int): LinearLayout {
        val size = dp(72)
        return LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL; gravity = Gravity.CENTER
            addView(TextView(this@MedicineCallActivity).apply {
                text = symbol; textSize = 28f; setTextColor(Color.WHITE); gravity = Gravity.CENTER
                background = GradientDrawable().apply { shape = GradientDrawable.OVAL; setColor(color); setSize(size, size) }
                layoutParams = LinearLayout.LayoutParams(size, size).apply { bottomMargin = dp(8) }
            })
            addView(tv(label, 13f, "#9C94C0"))
        }
    }

    private fun answerBtn(emoji: String, label: String, color: Int): LinearLayout {
        return LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL; gravity = Gravity.CENTER
            background = GradientDrawable().apply { setColor(color); cornerRadius = dp(18).toFloat() }
            setPadding(dp(16), dp(16), dp(16), dp(16))
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
            addView(TextView(this@MedicineCallActivity).apply {
                text = emoji; textSize = 34f; gravity = Gravity.CENTER
            })
            addView(vSpace(4))
            addView(tv(label, 14f, "#FFFFFF", Typeface.DEFAULT_BOLD))
        }
    }

    private fun tv(text: String, size: Float, hex: String, tf: Typeface = Typeface.DEFAULT) =
        TextView(this).apply {
            this.text = text; textSize = size
            setTextColor(Color.parseColor(hex)); gravity = Gravity.CENTER; typeface = tf
        }

    private fun vSpace(dp: Int) = View(this).apply {
        layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(dp))
    }
    private fun hSpace(dp: Int) = View(this).apply {
        layoutParams = LinearLayout.LayoutParams(dp(dp), 1)
    }

    private fun getYesLabel() = when(lang) {
        "hi"->"हाँ, ली";"mr"->"हो, घेतली";"gu"->"હા, લીધી"
        "ta"->"ஆம்";"te"->"అవును";"bn"->"হ্যাঁ"; else->"Yes, taken"
    }
    private fun getNoLabel() = when(lang) {
        "hi"->"अभी नहीं";"mr"->"अजून नाही";"gu"->"હજુ નહીં"
        "ta"->"இல்லை";"te"->"లేదు";"bn"->"না"; else->"Not yet"
    }
    private fun getListenHint() = when(lang) {
        "hi"->"\"हाँ\" या \"नहीं\" बोलिए या बटन दबाएं"
        "mr"->"\"हो\" किंवा \"नाही\" म्हणा किंवा बटण दाबा"
        "gu"->"\"હા\" અથવા \"ના\" બોલો અથવા બટન દબાવો"
        "ta"->"\"ஆமா\" அல்லது \"இல்லை\" சொல்லுங்கள்"
        "te"->"\"అవును\" లేదా \"లేదు\" చెప్పండి"
        "bn"->"\"হ্যাঁ\" বা \"না\" বলুন"
        else->"Say \"yes\" or \"no\", or tap a button"
    }

    private fun parseField(key: String): String? = try {
        JSONObject(payload).optString(key).takeIf { it.isNotEmpty() }
    } catch (_: Exception) { null }

    private fun parseFieldInt(key: String): Int? = try {
        val v = JSONObject(payload).optInt(key, -1); if (v == -1) null else v
    } catch (_: Exception) { null }

    private fun dp(v: Int) = TypedValue.applyDimension(
        TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), resources.displayMetrics).toInt()

    override fun onNewIntent(intent: Intent?) { super.onNewIntent(intent); setIntent(intent) }
    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {}
    override fun onDestroy() {
        tts?.stop(); tts?.shutdown()
        handler.removeCallbacksAndMessages(null); super.onDestroy()
    }
}
