package com.example.sentuh_aku

import android.app.Service
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewConfiguration
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import org.json.JSONObject
import kotlin.math.abs

data class ClickTarget(
    val id: Int,
    var x: Float,
    var y: Float,
    val delayMs: Long = 35L,
    val view: TextView
)

class OverlayService : Service() {

    private lateinit var windowManager: WindowManager
    private lateinit var controlBar: LinearLayout
    private lateinit var playPauseBtn: TextView
    private val targets = mutableListOf<ClickTarget>()

    private val handler = Handler(Looper.getMainLooper())
    private var isRunning = false
    private var currentIndex = 0
    private var defaultDelayMs = 35L
    private var initialX = 540f
    private var initialY = 1200f
    private var mode = "single"

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        intent?.getStringExtra("config")?.let { configStr ->
            try {
                val json = JSONObject(configStr)
                mode = json.optString("mode", "single")
                defaultDelayMs = json.optLong("delayMs", 35L).coerceAtLeast(10L)
                initialX = json.optDouble("x", 540.0).toFloat()
                initialY = json.optDouble("y", 1200.0).toFloat()
            } catch (_: Exception) {
                // Pertahankan nilai default jika JSON kosong atau tidak valid
            }
        }

        if (!::controlBar.isInitialized) {
            setupControlBar()
            addTargetMarker(initialX, initialY)
        }
        return START_NOT_STICKY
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

        playPauseBtn = createBarButton("▶", "#FF6F36") {
            toggleAutoClick()
        }
        controlBar.addView(playPauseBtn)

        if (mode == "multi") {
            val addBtn = createBarButton("+", "#055FA3") {
                val offset = targets.size * 80f
                addTargetMarker(400f + offset, 900f + offset)
            }
            controlBar.addView(addBtn)
        }

        val closeBtn = createBarButton("✕", "#055FA3") {
            stopSelf()
        }
        controlBar.addView(closeBtn)

        val params = overlayLayoutParams().apply {
            x = 20
            y = 400
        }
        makeDraggable(controlBar, params)
        windowManager.addView(controlBar, params)
    }

    private fun createBarButton(label: String, bgHex: String, onClick: () -> Unit): TextView {
        return TextView(this).apply {
            text = label
            textSize = 18f
            setTextColor(Color.WHITE)
            gravity = Gravity.CENTER
            background = GradientDrawable().apply {
                setColor(Color.parseColor(bgHex))
                shape = GradientDrawable.OVAL
            }
            val size = 104
            layoutParams = LinearLayout.LayoutParams(size, size).apply {
                setMargins(0, 8, 0, 8)
            }
            setOnClickListener { onClick() }
        }
    }

    private fun addTargetMarker(initX: Float, initY: Float) {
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

        val target = ClickTarget(
            id = id,
            x = initX,
            y = initY,
            delayMs = defaultDelayMs,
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
                    params.x = startX + (event.rawX - touchX).toInt()
                    params.y = startY + (event.rawY - touchY).toInt()
                    target.x = params.x + markerSize / 2f
                    target.y = params.y + markerSize / 2f
                    safeUpdateLayout(marker, params)
                    true
                }
                else -> false
            }
        }

        targets.add(target)
        windowManager.addView(marker, params)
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
            handler.removeCallbacksAndMessages(null)
        }
    }

    // Saat auto-click jalan, marker dibuat tembus sentuhan agar tidak memblokir klik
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

    private fun scheduleNextClick() {
        if (!isRunning || targets.isEmpty()) return
        val service = AutoClickAccessibilityService.instance
        if (service == null) {
            isRunning = false
            playPauseBtn.text = "▶"
            setMarkersTouchable(true)
            return
        }

        val target = targets[currentIndex]
        service.tap(target.x, target.y) {
            if (!isRunning) return@tap
            currentIndex = (currentIndex + 1) % targets.size
            handler.postDelayed({ scheduleNextClick() }, target.delayMs)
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
        handler.removeCallbacksAndMessages(null)
        if (::controlBar.isInitialized) safeRemoveView(controlBar)
        for (target in targets) {
            safeRemoveView(target.view)
        }
        targets.clear()
        super.onDestroy()
    }
}