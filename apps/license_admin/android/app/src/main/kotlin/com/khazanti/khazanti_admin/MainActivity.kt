package com.khazanti.khazanti_admin

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // No screenshots, screen recording or recent-apps preview of licences and keys.
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
}
