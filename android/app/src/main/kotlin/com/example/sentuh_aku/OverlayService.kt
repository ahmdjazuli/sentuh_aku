package com.example.sentuh_aku

import android.animation.Animator
import android.animation.AnimatorListenerAdapter
import android.animation.AnimatorSet
import android.animation.ObjectAnimator
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.SystemClock
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.util.Log
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewConfiguration
import android.view.WindowManager
import android.view.animation.DecelerateInterpolator
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import org.json.JSONObject
import kotlin.math.abs
import kotlin.random.Random

data class ClickTarget(
    val id: Int,
    var x: Float,
    var y: Float,
    val delayMs: Long = 5000L,
    val useRandomRange: Boolean = false,
    val delayMinMs: Long = 5000L,
    val delayMaxMs: Long = 10000L,
    val view: TextView
)

class OverlayService : Service() {

    companion object {
        private const val TAG = "SentuhAkuOverlay"
        private const val TAP_DURATION_MS = 120L
        private const val DEFAULT_GESTURE_OFFSET_X = 0f
        private const val DEFAULT_GESTURE_OFFSET_Y = 0f
    }

    private lateinit var windowManager: WindowManager
    private lateinit var controlBar: LinearLayout
    private lateinit var countdownBadge: TextView
    private lateinit var toggleCountdownBtn: TextView
    private lateinit var playPauseBtn: TextView
    private lateinit var addTargetBtn: TextView
    private val targets = mutableListOf<ClickTarget>()

    private val handler = Handler(Looper.getMainLooper())
    private var pendingClickRunnable: Runnable? = null
    private var isRunning = false
    private var showCountdown = true
    private var hapticOnClick = false
    private var lastHapticAtElapsedMs = 0L
    private var lastCancelToastAtElapsedMs = 0L
    private var currentIndex = 0
    private var defaultDelayMs = 5000L
    private var defaultUseRandomRange = false
    private var defaultMinDelayMs = 5000L
    private var defaultMaxDelayMs = 10000L
    private var initialX = 540f
    private var initialY = 1200f
    private var gestureOffsetX = DEFAULT_GESTURE_OFFSET_X
    private var gestureOffsetY = DEFAULT_GESTURE_OFFSET_Y
    private var mode = "single"
    private var currentSessionNonce = -1

    private var nextClickAtElapsedMs = 0L
    private var activeDelayMs = 5000L

    private val countdownTicker = object : Runnable {
        override fun run() {
            if (!isRunning || !showCountdown) return
            val remainingMs = (nextClickAtElapsedMs - SystemClock.elapsedRealtime()).coerceAtLeast(0L)
            updateCountdownText(remainingMs)
            handler.postDelayed(this, 50L)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val configuredTargets = mutableListOf<JSONObject>()
        var sessionNonce = -1

        intent?.getStringExtra("config")?.let { configStr ->
            try {
                val json = JSONObject(configStr)
                mode = json.optString("mode", "single")
                sessionNonce = json.optInt("sessionNonce", -1)
                defaultDelayMs = json.optLong("delayMs", 5000L).coerceAtLeast(10L)
                defaultUseRandomRange = json.optBoolean("useRandomRange", false)
                defaultMinDelayMs = json.optLong("delayMinMs", defaultDelayMs).coerceAtLeast(10L)
                defaultMaxDelayMs = json.optLong("delayMaxMs", defaultMinDelayMs)
                    .coerceAtLeast(defaultMinDelayMs)
                initialX = json.optDouble("x", 540.0).toFloat()
                initialY = json.optDouble("y", 1200.0).toFloat()
                gestureOffsetX = json.optDouble(
                    "gestureOffsetX",
                    DEFAULT_GESTURE_OFFSET_X.toDouble()
                ).toFloat()
                gestureOffsetY = json.optDouble(
                    "gestureOffsetY",
                    DEFAULT_GESTURE_OFFSET_Y.toDouble()
                ).toFloat()
                showCountdown = json.optBoolean("showCountdown", true)
                hapticOnClick = json.optBoolean("hapticOnClick", false)

                val targetsArray = json.optJSONArray("targets")
                if (targetsArray != null) {
                    for (i in 0 until targetsArray.length()) {
                        targetsArray.optJSONObject(i)?.let { configuredTargets.add(it) }
                    }
                }
            } catch (_: Exception) {
                // Pertahankan nilai default jika JSON kosong atau tidak valid
            }
        }

        val isFirstInit = !::controlBar.isInitialized
        val shouldRebuildTargets = isFirstInit ||
            (sessionNonce != -1 && sessionNonce != currentSessionNonce)

        if (isFirstInit) {
            setupControlBar()
        }
        currentSessionNonce = sessionNonce

        if (::addTargetBtn.isInitialized) {
            addTargetBtn.visibility = if (mode == "multi") View.VISIBLE else View.GONE
        }

        if (shouldRebuildTargets) {
            rebuildTargets(configuredTargets)
        } else {
            applyCountdownVisibility()
        }
        return START_NOT_STICKY
    }

    private fun clearScheduledClicks() {
        pendingClickRunnable?.let { handler.removeCallbacks(it) }
        pendingClickRunnable = null
        handler.removeCallbacks(countdownTicker)
    }

    private fun rebuildTargets(configuredTargets: List<JSONObject>) {
        isRunning = false
        clearScheduledClicks()
        currentIndex = 0

        if (::playPauseBtn.isInitialized) playPauseBtn.text = "▶"
        if (::countdownBadge.isInitialized) countdownBadge.text = "--"

        for (target in targets) {
            safeRemoveView(target.view)
        }
        targets.clear()

        if (mode == "multi" && configuredTargets.isNotEmpty()) {
            configuredTargets.forEachIndexed { idx, obj ->
                val tx = obj.optDouble("x", (380 + idx * 200).toDouble()).toFloat()
                val ty = obj.optDouble("y", (900 + idx * 260).toDouble()).toFloat()
                val tDelay = obj.optLong("delayMs", defaultDelayMs).coerceAtLeast(10L)
                val tUseRange = obj.optBoolean("useRandomRange", false)
                val tMin = obj.optLong("delayMinMs", tDelay).coerceAtLeast(10L)
                val tMax = obj.optLong("delayMaxMs", tMin).coerceAtLeast(tMin)
                addTargetMarker(tx, ty, tDelay, tUseRange, tMin, tMax)
            }
        } else {
            addTargetMarker(
                initX = initialX,
                initY = initialY,
                customDelayMs = defaultDelayMs,
                useRandomRange = defaultUseRandomRange,
                minDelayMs = defaultMinDelayMs,
                maxDelayMs = defaultMaxDelayMs
            )
        }

        applyCountdownVisibility()
    }

    private fun overlayLayoutParams(
        width: Int = WindowManager.LayoutParams.WRAP_CONTENT,
        height: Int = WindowManager.LayoutParams.WRAP_CONTENT,
        touchable: Boolean = true
    ): WindowManager.LayoutParams {
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        var flags = WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
        if (!touchable) {
            flags = flags or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE
        }

        return WindowManager.LayoutParams(width, height, type, flags, PixelFormat.TRANSLUCENT).apply {
            gravity = Gravity.TOP or Gravity.START
        }
    }

    private fun setupControlBar() {
        controlBar = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(12, 16, 12, 16)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#04397E"))
                cornerRadius = 28f
                setStroke(3, Color.parseColor("#29B1E6"))
            }
        }

        countdownBadge = TextView(this).apply {
            text = "--"
            textSize = 11f
            setTextColor(Color.parseColor("#C5F1F8"))
            gravity = Gravity.CENTER
            setPadding(10, 6, 10, 6)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#CC022352"))
                cornerRadius = 16f
                setStroke(2, Color.parseColor("#29B1E6"))
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                setMargins(0, 0, 0, 8)
            }
        }
        controlBar.addView(countdownBadge)

        playPauseBtn = createBarButton("▶", "#FF6F36") {
            toggleAutoClick()
        }
        controlBar.addView(playPauseBtn)

        toggleCountdownBtn = createBarButton("⏱", "#055FA3") {
            showCountdown = !showCountdown
            applyCountdownVisibility()
        }
        controlBar.addView(toggleCountdownBtn)

        addTargetBtn = createBarButton("+", "#055FA3") {
            val offset = targets.size * 80f
            val last = targets.lastOrNull()
            addTargetMarker(
                initX = 400f + offset,
                initY = 900f + offset,
                customDelayMs = last?.delayMs ?: defaultDelayMs,
                useRandomRange = last?.useRandomRange ?: defaultUseRandomRange,
                minDelayMs = last?.delayMinMs ?: defaultMinDelayMs,
                maxDelayMs = last?.delayMaxMs ?: defaultMaxDelayMs
            )
        }.apply {
            visibility = if (mode == "multi") View.VISIBLE else View.GONE
        }
        controlBar.addView(addTargetBtn)

        val closeBtn = createBarButton("✕", "#055FA3") {
            stopSelf()
        }
        controlBar.addView(closeBtn)

        applyCountdownVisibility()

        val params = overlayLayoutParams().apply {
            x = 20
            y = 400
        }
        makeDraggable(controlBar, params)
        windowManager.addView(controlBar, params)
    }

    private fun applyCountdownVisibility() {
        if (!::countdownBadge.isInitialized || !::toggleCountdownBtn.isInitialized) return
        countdownBadge.visibility = if (showCountdown) View.VISIBLE else View.GONE
        toggleCountdownBtn.text = if (showCountdown) "⏱" else "🙈"
        toggleCountdownBtn.background = GradientDrawable().apply {
            setColor(Color.parseColor(if (showCountdown) "#055FA3" else "#3A4B63"))
            shape = GradientDrawable.OVAL
        }

        handler.removeCallbacks(countdownTicker)
        if (isRunning && showCountdown) {
            handler.post(countdownTicker)
        } else {
            countdownBadge.text = if (isRunning) "••" else "--"
        }
    }

    private fun updateCountdownText(remainingMs: Long) {
        if (!::countdownBadge.isInitialized) return
        countdownBadge.text = when {
            activeDelayMs >= 60_000L -> "${(remainingMs / 1000.0).toInt().coerceAtLeast(0)}d"
            activeDelayMs >= 1_000L -> String.format("%.1fs", remainingMs / 1000f)
            else -> "${remainingMs}ms"
        }
    }

    private fun createBarButton(label: String, bgHex: String, onClick: () -> Unit): TextView {
        return TextView(this).apply {
            text = label
            textSize = 17f
            setTextColor(Color.WHITE)
            gravity = Gravity.CENTER
            background = GradientDrawable().apply {
                setColor(Color.parseColor(bgHex))
                shape = GradientDrawable.OVAL
            }
            val size = 100
            layoutParams = LinearLayout.LayoutParams(size, size).apply {
                setMargins(0, 6, 0, 6)
            }
            setOnClickListener { onClick() }
        }
    }

    private fun syncTargetScreenCenter(target: ClickTarget, params: WindowManager.LayoutParams, markerSize: Int) {
        if (target.view.isAttachedToWindow) {
            val loc = IntArray(2)
            target.view.getLocationOnScreen(loc)
            val width = if (target.view.width > 0) target.view.width else markerSize
            val height = if (target.view.height > 0) target.view.height else markerSize
            target.x = loc[0] + width / 2f
            target.y = loc[1] + height / 2f
        } else {
            target.x = params.x + markerSize / 2f
            target.y = params.y + markerSize / 2f
        }
    }

    private fun addTargetMarker(
        initX: Float,
        initY: Float,
        customDelayMs: Long = defaultDelayMs,
        useRandomRange: Boolean = false,
        minDelayMs: Long = customDelayMs,
        maxDelayMs: Long = customDelayMs
    ) {
        val id = targets.size + 1
        val markerSize = 100
        val marker = TextView(this).apply {
            text = id.toString()
            textSize = 16f
            setTextColor(Color.WHITE)
            gravity = Gravity.CENTER
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#88055FA3"))
                shape = GradientDrawable.OVAL
                setStroke(6, Color.parseColor("#FF6F36"))
            }
        }

        val params = overlayLayoutParams(markerSize, markerSize, touchable = true).apply {
            x = (initX - markerSize / 2f).toInt()
            y = (initY - markerSize / 2f).toInt()
        }

        val safeMin = minDelayMs.coerceAtLeast(10L)
        val safeMax = maxDelayMs.coerceAtLeast(safeMin)
        val target = ClickTarget(
            id = id,
            x = initX,
            y = initY,
            delayMs = customDelayMs.coerceAtLeast(10L),
            useRandomRange = useRandomRange,
            delayMinMs = safeMin,
            delayMaxMs = safeMax,
            view = marker
        )

        var startX = 0
        var startY = 0
        var touchX = 0f
        var touchY = 0f
        marker.setOnTouchListener { _, event ->
            if (isRunning) return@setOnTouchListener false
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    startX = params.x
                    startY = params.y
                    touchX = event.rawX
                    touchY = event.rawY
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val metrics = resources.displayMetrics
                    val maxLeft = (metrics.widthPixels - markerSize).coerceAtLeast(0)
                    val maxTop = (metrics.heightPixels).coerceAtLeast(0)
                    params.x = (startX + (event.rawX - touchX).toInt()).coerceIn(0, maxLeft)
                    params.y = (startY + (event.rawY - touchY).toInt()).coerceIn(0, maxTop)
                    safeUpdateLayout(marker, params)
                    syncTargetScreenCenter(target, params, markerSize)
                    true
                }
                MotionEvent.ACTION_UP -> {
                    syncTargetScreenCenter(target, params, markerSize)
                    Log.d(
                        TAG,
                        "marker id=${target.id} raw=(${event.rawX}, ${event.rawY}) params=(${params.x}, ${params.y}) center=(${target.x}, ${target.y})"
                    )
                    true
                }
                else -> false
            }
        }

        targets.add(target)
        windowManager.addView(marker, params)
        marker.post { syncTargetScreenCenter(target, params, markerSize) }
    }

    private fun makeDraggable(view: View, params: WindowManager.LayoutParams) {
        val touchSlop = ViewConfiguration.get(this).scaledTouchSlop
        var startX = 0
        var startY = 0
        var touchX = 0f
        var touchY = 0f
        var isDragging = false

        view.setOnTouchListener { _, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    startX = params.x
                    startY = params.y
                    touchX = event.rawX
                    touchY = event.rawY
                    isDragging = false
                    false
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = event.rawX - touchX
                    val dy = event.rawY - touchY
                    if (!isDragging && (abs(dx) > touchSlop || abs(dy) > touchSlop)) {
                        isDragging = true
                    }
                    if (isDragging) {
                        params.x = startX + dx.toInt()
                        params.y = startY + dy.toInt()
                        safeUpdateLayout(view, params)
                        true
                    } else {
                        false
                    }
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    val wasDragging = isDragging
                    if (wasDragging) {
                        Log.d(
                            TAG,
                            "bar raw=(${event.rawX}, ${event.rawY}) params=(${params.x}, ${params.y})"
                        )
                    }
                    isDragging = false
                    wasDragging
                }
                else -> false
            }
        }
    }

    private fun toggleAutoClick() {
        if (!isRunning && AutoClickAccessibilityService.instance == null) {
            Toast.makeText(
                this,
                "Aktifkan Layanan Aksesibilitas Sentuh Aku terlebih dahulu.",
                Toast.LENGTH_SHORT
            ).show()
            return
        }

        isRunning = !isRunning
        playPauseBtn.text = if (isRunning) "⏸" else "▶"
        setMarkersTouchable(!isRunning)

        if (isRunning) {
            currentIndex = 0
            scheduleNextClick()
        } else {
            clearScheduledClicks()
            countdownBadge.text = "--"
        }
    }

    private fun setMarkersTouchable(touchable: Boolean) {
        for (target in targets) {
            val lp = target.view.layoutParams as WindowManager.LayoutParams
            lp.flags = if (touchable) {
                lp.flags and WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE.inv()
            } else {
                lp.flags or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE
            }
            safeUpdateLayout(target.view, lp)
        }
    }

    private fun resolveDelayMs(target: ClickTarget): Long {
        if (!target.useRandomRange) return target.delayMs.coerceAtLeast(10L)
        val min = target.delayMinMs.coerceAtLeast(10L)
        val max = target.delayMaxMs.coerceAtLeast(min)
        if (max == min) return min
        return Random.nextLong(min, max + 1L)
    }

    private fun scheduleNextClick() {
        if (!isRunning || targets.isEmpty()) return
        val service = AutoClickAccessibilityService.instance
        if (service == null) {
            isRunning = false
            playPauseBtn.text = "▶"
            setMarkersTouchable(true)
            clearScheduledClicks()
            countdownBadge.text = "--"
            return
        }

        val target = targets[currentIndex]
        val lp = target.view.layoutParams as WindowManager.LayoutParams
        syncTargetScreenCenter(target, lp, 100)

        val computedDelayMs = resolveDelayMs(target)
        activeDelayMs = computedDelayMs
        nextClickAtElapsedMs = SystemClock.elapsedRealtime()
        applyCountdownVisibility()

        val displayMetrics = resources.displayMetrics
        val maxX = (displayMetrics.widthPixels - 2).toFloat().coerceAtLeast(1f)
        val maxY = (displayMetrics.heightPixels - 2).toFloat().coerceAtLeast(1f)
        val clampedX = (target.x + gestureOffsetX).coerceIn(1f, maxX)
        val clampedY = (target.y + gestureOffsetY).coerceIn(1f, maxY)

        service.tap(clampedX, clampedY, durationMs = TAP_DURATION_MS) { success ->
            if (!isRunning) return@tap
            Log.d(
                TAG,
                "tap id=${target.id} center=(${target.x}, ${target.y}) offset=($gestureOffsetX, $gestureOffsetY) at=($clampedX, $clampedY) success=$success"
            )
            handler.post {
                showTapFeedback(target, gestureSucceeded = success)
                if (!success) {
                    val now = SystemClock.elapsedRealtime()
                    if (now - lastCancelToastAtElapsedMs > 3000L) {
                        lastCancelToastAtElapsedMs = now
                        Toast.makeText(
                            this,
                            "Klik dibatalkan sistem di area ini.",
                            Toast.LENGTH_SHORT
                        ).show()
                    }
                }
            }
            currentIndex = (currentIndex + 1) % targets.size
            nextClickAtElapsedMs = SystemClock.elapsedRealtime() + computedDelayMs
            pendingClickRunnable?.let { handler.removeCallbacks(it) }
            val nextRunnable = Runnable { scheduleNextClick() }
            pendingClickRunnable = nextRunnable
            handler.postDelayed(nextRunnable, computedDelayMs)
        }
    }

    private fun triggerHapticFeedback() {
        if (!hapticOnClick) return
        val now = SystemClock.elapsedRealtime()
        if (now - lastHapticAtElapsedMs < 120L) return
        lastHapticAtElapsedMs = now

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                manager?.defaultVibrator?.vibrate(
                    VibrationEffect.createOneShot(35L, 160)
                )
            } else {
                @Suppress("DEPRECATION")
                val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    vibrator?.vibrate(VibrationEffect.createOneShot(35L, 160))
                } else {
                    @Suppress("DEPRECATION")
                    vibrator?.vibrate(35L)
                }
            }
        } catch (_: Exception) {
            // Abaikan jika perangkat tidak mendukung getar atau izin ditolak
        }
    }

    private fun showTapFeedback(target: ClickTarget, gestureSucceeded: Boolean = true) {
        if (gestureSucceeded) {
            triggerHapticFeedback()
        }

        val activeStrokeColor = if (gestureSucceeded) {
            Color.parseColor("#C5F1F8")
        } else {
            Color.parseColor("#FFE066")
        }

        target.view.animate().cancel()
        target.view.scaleX = 1.28f
        target.view.scaleY = 1.28f
        target.view.background = GradientDrawable().apply {
            setColor(Color.parseColor("#CCFF6F36"))
            shape = GradientDrawable.OVAL
            setStroke(7, activeStrokeColor)
        }
        target.view.animate()
            .scaleX(1f)
            .scaleY(1f)
            .setDuration(220L)
            .withEndAction {
                target.view.background = GradientDrawable().apply {
                    setColor(Color.parseColor("#88055FA3"))
                    shape = GradientDrawable.OVAL
                    setStroke(6, Color.parseColor("#FF6F36"))
                }
            }
            .start()

        val pulseSize = 148
        val pulseView = View(this).apply {
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#44FF6F36"))
                shape = GradientDrawable.OVAL
                setStroke(6, if (gestureSucceeded) Color.parseColor("#29B1E6") else activeStrokeColor)
            }
            alpha = 0.95f
            scaleX = 0.45f
            scaleY = 0.45f
        }

        val pulseParams = overlayLayoutParams(pulseSize, pulseSize, touchable = false).apply {
            x = (target.x - pulseSize / 2f).toInt()
            y = (target.y - pulseSize / 2f).toInt()
        }

        try {
            windowManager.addView(pulseView, pulseParams)
        } catch (_: Exception) {
            return
        }

        val scaleXAnim = ObjectAnimator.ofFloat(pulseView, View.SCALE_X, 0.45f, 1.55f)
        val scaleYAnim = ObjectAnimator.ofFloat(pulseView, View.SCALE_Y, 0.45f, 1.55f)
        val alphaAnim = ObjectAnimator.ofFloat(pulseView, View.ALPHA, 0.95f, 0f)

        AnimatorSet().apply {
            playTogether(scaleXAnim, scaleYAnim, alphaAnim)
            duration = 340L
            interpolator = DecelerateInterpolator()
            addListener(object : AnimatorListenerAdapter() {
                override fun onAnimationEnd(animation: Animator) {
                    safeRemoveView(pulseView)
                }
            })
            start()
        }
    }

    private fun safeUpdateLayout(view: View, params: WindowManager.LayoutParams) {
        try {
            if (view.isAttachedToWindow) {
                windowManager.updateViewLayout(view, params)
            }
        } catch (_: IllegalArgumentException) {
            // Abaikan jika view sudah dilepas
        }
    }

    private fun safeRemoveView(view: View) {
        try {
            windowManager.removeView(view)
        } catch (_: IllegalArgumentException) {
            // Abaikan jika view belum terpasang atau sudah dilepas
        }
    }

    override fun onDestroy() {
        isRunning = false
        clearScheduledClicks()
        if (::controlBar.isInitialized) safeRemoveView(controlBar)
        for (target in targets) {
            safeRemoveView(target.view)
        }
        targets.clear()
        super.onDestroy()
    }
}