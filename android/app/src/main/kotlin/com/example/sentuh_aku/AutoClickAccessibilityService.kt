package com.example.sentuh_aku

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.graphics.Path
import android.util.Log
import android.view.accessibility.AccessibilityEvent

class AutoClickAccessibilityService : AccessibilityService() {

    companion object {
        private const val TAG = "SentuhAkuA11y"

        @Volatile
        var instance: AutoClickAccessibilityService? = null
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // Tidak perlu memproses event UI untuk mode klik/geser koordinat
    }

    override fun onInterrupt() {
        // Tidak ada aksi khusus saat diinterupsi
    }

    override fun onDestroy() {
        if (instance == this) {
            instance = null
        }
        super.onDestroy()
    }

    fun tap(
        x: Float,
        y: Float,
        durationMs: Long = 80L,
        onDone: ((success: Boolean) -> Unit)? = null
    ) {
        val safeDuration = durationMs.coerceIn(25L, 600L)
        val path = Path().apply {
            moveTo(x, y)
        }
        val stroke = GestureDescription.StrokeDescription(path, 0L, safeDuration)
        val gesture = GestureDescription.Builder()
            .addStroke(stroke)
            .build()

        val dispatched = try {
            dispatchGesture(
                gesture,
                object : GestureResultCallback() {
                    override fun onCompleted(gestureDescription: GestureDescription?) {
                        onDone?.invoke(true)
                    }

                    override fun onCancelled(gestureDescription: GestureDescription?) {
                        Log.w(TAG, "Gesture cancelled at ($x, $y) duration=${safeDuration}ms")
                        onDone?.invoke(false)
                    }
                },
                null
            )
        } catch (e: Exception) {
            Log.e(TAG, "dispatchGesture error at ($x, $y)", e)
            false
        }

        if (!dispatched) {
            Log.w(TAG, "dispatchGesture returned false at ($x, $y)")
            onDone?.invoke(false)
        }
    }
}