package org.strada.mobile

import android.webkit.JavascriptInterface

object StradaBridge {
    init {
        System.loadLibrary("strada_app")
        nativeInit()
    }

    private external fun nativeInit(): Int
    private external fun nativeHtml(): String
    private external fun nativeRpc(method: String, argsJson: String): String

    fun html(): String = nativeHtml()

    @JavascriptInterface
    fun rpc(method: String, argsJson: String): String = nativeRpc(method, argsJson)
}
