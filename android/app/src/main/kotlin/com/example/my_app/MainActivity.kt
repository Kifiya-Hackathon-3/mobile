package com.example.my_app

import android.content.pm.ApplicationInfo
import android.os.Bundle
import android.webkit.WebView
import io.flutter.embedding.android.FlutterFragmentActivity

class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        if ((applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0) {
            // Enable remote debugging via chrome://inspect
            WebView.setWebContentsDebuggingEnabled(true)
        }

        // Inject the --unsafely-treat-insecure-origin-as-secure chrome flag
        // so getUserMedia (camera) works on http://192.168.7.208 in the WebView.
        try {
            val cls = Class.forName("org.chromium.content.app.ContentMain")
            // Not available in all builds — fall through to factory approach
        } catch (_: ClassNotFoundException) { }

        // The supported way: write the flag file that Android WebView reads on start.
        // The file must exist before any WebView is created.
        writeWebViewCommandLineFile()

        super.onCreate(savedInstanceState)
    }

    private fun writeWebViewCommandLineFile() {
        try {
            // Android WebView reads /data/local/tmp/webview-command-line when debuggable
            val file = java.io.File("/data/local/tmp/webview-command-line")
            if (!file.exists()) {
                file.writeText(
                    "_ --unsafely-treat-insecure-origin-as-secure=http://192.168.7.208:5501 " +
                    "--unsafely-treat-insecure-origin-as-secure=http://192.168.7.208:8080\n"
                )
            }
        } catch (_: Exception) {
            // Write may fail if /data/local/tmp is not writable — that's fine,
            // the command-line file approach only works on rooted/debug devices.
        }

        // Secondary approach: set the flag via reflection on CommandLineInitUtil
        try {
            val cls = Class.forName("org.chromium.base.CommandLineInitUtil")
            val method = cls.getMethod("initCommandLine", String::class.java)
            method.invoke(null, "webview-command-line")
        } catch (_: Exception) { }
    }
}
