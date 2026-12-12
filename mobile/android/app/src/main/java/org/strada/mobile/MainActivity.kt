package org.strada.mobile

import android.annotation.SuppressLint
import android.graphics.Color
import android.os.Bundle
import android.webkit.WebView
import androidx.activity.ComponentActivity

class MainActivity : ComponentActivity() {
    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val webView = WebView(this).apply {
            setBackgroundColor(Color.parseColor("#0B1120"))
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            addJavascriptInterface(StradaBridge, "StradaAndroid")
            loadDataWithBaseURL("https://app.strada.local/", StradaBridge.html(), "text/html", "UTF-8", null)
        }

        setContentView(webView)
    }
}
