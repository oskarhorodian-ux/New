package com.chesshelper

import android.app.Activity
import android.content.Intent
import android.media.projection.MediaProjectionManager
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.view.Gravity
import android.widget.*

class MainActivity : Activity() {
    private val purple = Color.rgb(153, 92, 255)
    private val captureRequest = 4102
    private lateinit var status: TextView

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = Color.rgb(12, 10, 20)
        window.navigationBarColor = Color.rgb(12, 10, 20)
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(24, 34, 24, 24)
            setBackgroundColor(Color.rgb(13, 11, 22))
        }
        val logo = ImageView(this).apply {
            setImageResource(com.chesshelper.R.drawable.ic_launcher_foreground)
            scaleType = ImageView.ScaleType.FIT_CENTER
            contentDescription = "Chess Helper"
        }
        val title = TextView(this).apply {
            text = "CHESS HELPER"
            textSize = 26f
            setTextColor(Color.WHITE)
            gravity = Gravity.CENTER
        }
        val subtitle = TextView(this).apply {
            text = "Подсказки и анализ поверх открытой шахматной доски"
            textSize = 14f
            setTextColor(Color.LTGRAY)
            gravity = Gravity.CENTER
        }
        status = TextView(this).apply {
            text = "Шаг 1 — разреши захват экрана.\nШаг 2 — разреши показ поверх других приложений.\nШаг 3 — включи помощник."
            textSize = 14f
            setTextColor(Color.rgb(230, 215, 255))
            gravity = Gravity.CENTER
            setPadding(8, 24, 8, 18)
        }
        root.addView(logo, LinearLayout.LayoutParams(116, 116).apply { bottomMargin = 8 })
        root.addView(title); root.addView(subtitle)
        root.addView(status)
        root.addView(actionButton("1. Разрешить трансляцию экрана") { requestCapture() })
        root.addView(actionButton("2. Разрешить показ поверх других приложений") { requestOverlay() })
        root.addView(actionButton("3. Включить / выключить помощник") { toggleOverlay() })
        val note = TextView(this).apply {
            text = "Без встроенной шахматной доски. Захват экрана работает после твоего разрешения. Сейчас доступны ручной FEN-анализ и подсказки; автоматическое распознавание фигур ещё разрабатывается."
            textSize = 12f
            setTextColor(Color.rgb(205, 197, 219))
            setPadding(8, 24, 8, 0)
            gravity = Gravity.CENTER
        }
        root.addView(note)
        val scroll = ScrollView(this).apply {
            isFillViewport = true
            addView(root)
        }
        setContentView(scroll)
    }

    private fun actionButton(label: String, action: () -> Unit): TextView = TextView(this).apply {
        text = label
        textSize = 15f
        gravity = Gravity.CENTER
        textAlignment = android.view.View.TEXT_ALIGNMENT_CENTER
        setTextColor(Color.WHITE)
        setPadding(16, 12, 16, 12)
        minHeight = 62
        background = GradientDrawable().apply {
            setColor(Color.rgb(66, 42, 105))
            cornerRadius = 18f
            setStroke(2, purple)
        }
        isClickable = true
        isFocusable = true
        setOnClickListener { action() }
        val p = LinearLayout.LayoutParams(-1, -2)
        p.setMargins(0, 9, 0, 9)
        layoutParams = p
    }

    private fun requestCapture() {
        val manager = getSystemService(MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
        startActivityForResult(manager.createScreenCaptureIntent(), captureRequest)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == captureRequest) {
            if (resultCode == RESULT_OK && data != null) {
                CaptureGrant.resultCode = resultCode
                CaptureGrant.data = data
                status.text = "Разрешение трансляции получено"
            } else status.text = "Трансляция экрана не разрешена"
        }
    }

    private fun requestOverlay() {
        if (!Settings.canDrawOverlays(this)) {
            startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName")))
        } else status.text = "Разрешение поверх других уже включено"
    }

    private fun toggleOverlay() {
        if (CaptureGrant.resultCode != RESULT_OK || CaptureGrant.data == null) {
            status.text = "Сначала разреши трансляцию экрана"
            requestCapture()
            return
        }
        if (!Settings.canDrawOverlays(this)) {
            status.text = "Сначала разреши отображение поверх других приложений"
            requestOverlay()
            return
        }
        val intent = Intent(this, OverlayService::class.java)
        if (OverlayService.running) {
            stopService(intent)
            status.text = "Помощник выключен"
        } else {
            if (android.os.Build.VERSION.SDK_INT >= 26) startForegroundService(intent) else startService(intent)
            status.text = "Плавающая кнопка включена"
        }
    }
}

object CaptureGrant {
    var resultCode: Int = Activity.RESULT_CANCELED
    var data: Intent? = null
}
