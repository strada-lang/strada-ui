package org.strada.mobile

import android.annotation.SuppressLint
import android.app.Activity
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.webkit.JavascriptInterface
import android.webkit.WebView
import androidx.activity.ComponentActivity
import org.json.JSONObject

class StradaDeviceAndroid(private val activity: Activity, private val webView: WebView) {
    private val prefs = activity.getSharedPreferences("strada_secure_store", Context.MODE_PRIVATE)

    @JavascriptInterface
    fun invoke(id: Int, action: String, payloadJson: String): String {
        val payload = try { JSONObject(payloadJson) } catch (_: Exception) { JSONObject() }
        return try {
            val result: Any = when (action) {
                "haptic" -> {
                    val vib = activity.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        vib?.vibrate(VibrationEffect.createOneShot(25, VibrationEffect.DEFAULT_AMPLITUDE))
                    } else {
                        @Suppress("DEPRECATION")
                        vib?.vibrate(25)
                    }
                    true
                }
                "secure_set" -> {
                    val key = payload.optString("key", "")
                    val value = payload.optString("value", "")
                    if (key.isEmpty()) throw IllegalArgumentException("secure_set requires key")
                    prefs.edit().putString(key, value).apply()
                    true
                }
                "secure_get" -> {
                    val key = payload.optString("key", "")
                    if (prefs.contains(key)) prefs.getString(key, "") ?: "" else JSONObject.NULL
                }
                "secure_delete" -> {
                    val key = payload.optString("key", "")
                    prefs.edit().remove(key).apply()
                    true
                }
                "share" -> {
                    val text = payload.optString("text", "")
                    activity.runOnUiThread {
                        val intent = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, text)
                        }
                        activity.startActivity(Intent.createChooser(intent, "Share"))
                    }
                    true
                }
                "notify" -> {
                    // NotificationChannel + NotificationCompat wiring happens in app-specific builds
                    true
                }
                "clipboard_get" -> {
                    val cm = activity.getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager
                    cm?.primaryClip?.getItemAt(0)?.text?.toString() ?: ""
                }
                "clipboard_set" -> {
                    val text = payload.optString("text", "")
                    activity.runOnUiThread {
                        val cm = activity.getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager
                        cm?.setPrimaryClip(ClipData.newPlainText("strada", text))
                    }
                    true
                }
                "device_info" -> JSONObject().apply {
                    put("platform", "android")
                    put("model", Build.MODEL)
                    put("manufacturer", Build.MANUFACTURER)
                    put("system_version", Build.VERSION.RELEASE)
                    put("sdk_int", Build.VERSION.SDK_INT)
                }
                "pick_photo" -> {
                    activity.runOnUiThread {
                        val intent = Intent(Intent.ACTION_GET_CONTENT).apply { type = "image/*" }
                        activity.startActivityForResult(intent, 1001)
                    }
                    JSONObject.NULL
                }
                "biometric_auth" -> {
                    // BiometricPrompt integration requires FragmentActivity/androidx.biometric dependency
                    return JSONObject().put("ok", 0).put("error", "biometric_auth requires androidx.biometric").toString()
                }
                else -> return JSONObject().put("ok", 0).put("error", "Unknown device action: $action").toString()
            }
            JSONObject().put("ok", 1).put("result", result).toString()
        } catch (e: Exception) {
            JSONObject().put("ok", 0).put("error", e.message ?: "device error").toString()
        }
    }
}

class MainActivity : ComponentActivity() {
    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val webView = WebView(this).apply {
            setBackgroundColor(Color.parseColor("#0B1120"))
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            addJavascriptInterface(StradaBridge, "StradaAndroid")
            addJavascriptInterface(StradaDeviceAndroid(this@MainActivity, this), "StradaDevice")
            loadDataWithBaseURL("https://app.strada.local/", StradaBridge.html(), "text/html", "UTF-8", null)
        }

        setContentView(webView)
    }
}
