package com.example.sound_assist

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.net.Uri
import android.media.AudioManager
import com.example.sound_assist.audio.ListeningService
import com.example.sound_assist.audio.Routes
import com.example.sound_assist.audio.Tuning
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    private val handler = Handler(Looper.getMainLooper())
    private var sink: EventChannel.EventSink? = null
    private var resumed = false
    private var background = true
    private var permission: MethodChannel.Result? = null
    private var export: MethodChannel.Result? = null
    private var appVisible = false

    private val tick = object : Runnable {
        override fun run() {
            val target = sink ?: return
            if (!appVisible) return
            target.success(snapshot())
            handler.postDelayed(this, 300)
        }
    }

    private fun snapshot() = ListeningService.snapshot(this) + mapOf(
        "micGranted" to (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED),
        "cellularSupported" to (Build.VERSION.SDK_INT >= 31 &&
            packageManager.hasSystemFeature(PackageManager.FEATURE_TELEPHONY)),
        "cellularPermission" to (checkSelfPermission(Manifest.permission.READ_PHONE_STATE) == PackageManager.PERMISSION_GRANTED),
        "batteryExempt" to getSystemService(PowerManager::class.java).isIgnoringBatteryOptimizations(packageName),
    )

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val messenger = engine.dartExecutor.binaryMessenger
        EventChannel(messenger, "hearclear/status").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                sink = events
                handler.removeCallbacks(tick)
                handler.post(tick)
            }

            override fun onCancel(arguments: Any?) {
                sink = null
                handler.removeCallbacks(tick)
            }
        })
        MethodChannel(messenger, "hearclear/control").setMethodCallHandler { call, result ->
            when (call.method) {
                "snapshot" -> result.success(snapshot())
                "permission" -> {
                    if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
                        result.success(true)
                    } else if (permission != null) {
                        result.error("busy", null, null)
                    } else {
                        permission = result
                        requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), MIC)
                    }
                }
                "start" -> {
                    val id = call.argument<Int>("id")
                    when {
                        !resumed -> result.error("backgroundRestricted", null, null)
                        id == null || Routes.outputs(getSystemService(AudioManager::class.java)).none { it.id == id } ->
                            result.error("noOutput", null, null)
                        checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED ->
                            result.error("micDenied", null, null)
                        else -> {
                            ListeningService.launch(this, id, Tuning.from(call.argument<Map<*, *>>("audio").orEmpty()),
                                call.argument<Boolean>("arabic") == true)
                            result.success(snapshot())
                        }
                    }
                }
                "stop" -> {
                    ListeningService.stop(this)
                    result.success(snapshot())
                }
                "mute" -> {
                    ListeningService.current?.mute(call.arguments == true)
                    result.success(snapshot())
                }
                "resume" -> {
                    if (resumed) ListeningService.current?.resume()
                    result.success(snapshot())
                }
                "configure" -> {
                    ListeningService.current?.configure(Tuning.from(call.arguments as? Map<*, *> ?: emptyMap<Any, Any>()))
                    result.success(null)
                }
                "background" -> {
                    background = call.arguments == true
                    result.success(null)
                }
                "notifications" -> {
                    if (Build.VERSION.SDK_INT >= 33) requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 43)
                    result.success(null)
                }
                "callPermission" -> {
                    if (Build.VERSION.SDK_INT >= 31 &&
                        checkSelfPermission(Manifest.permission.READ_PHONE_STATE) != PackageManager.PERMISSION_GRANTED) {
                        requestPermissions(arrayOf(Manifest.permission.READ_PHONE_STATE), CALL_STATE)
                    }
                    result.success(null)
                }
                "appSettings" -> {
                    startActivity(appSettingsIntent())
                    result.success(null)
                }
                "batterySettings" -> {
                    try {
                        startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                    } catch (_: android.content.ActivityNotFoundException) {
                        startActivity(appSettingsIntent())
                    }
                    result.success(null)
                }
                "export" -> {
                    if (export != null) {
                        result.error("busy", null, null)
                    } else {
                        export = result
                        try {
                            startActivityForResult(Intent(Intent.ACTION_CREATE_DOCUMENT).setType("application/json")
                                .addCategory(Intent.CATEGORY_OPENABLE)
                                .putExtra(Intent.EXTRA_LOCAL_ONLY, true)
                                .putExtra(Intent.EXTRA_TITLE, "hearclear-diagnostics.json"), EXPORT)
                        } catch (_: RuntimeException) {
                            export = null
                            result.error("exportFailed", null, null)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onStart() {
        super.onStart()
        appVisible = true
        handler.removeCallbacks(tick)
        handler.post(tick)
    }

    override fun onResume() {
        super.onResume()
        resumed = true
        ListeningService.current?.updateCallMonitoring()
        resumeFromNotification(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (resumed) resumeFromNotification(intent)
    }

    private fun resumeFromNotification(intent: Intent?) {
        if (intent?.action != ListeningService.ACTION_RESUME) return
        val token = intent.getStringExtra(ListeningService.EXTRA_RESUME_TOKEN)
        intent.action = null
        intent.removeExtra(ListeningService.EXTRA_RESUME_TOKEN)
        ListeningService.current?.resumeFromNotification(token)
    }

    private fun appSettingsIntent() =
        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))

    override fun onPause() {
        resumed = false
        super.onPause()
    }

    override fun onStop() {
        appVisible = false
        handler.removeCallbacks(tick)
        if (!background && !isChangingConfigurations) ListeningService.stop(this)
        super.onStop()
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, results: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, results)
        if (requestCode == MIC) {
            permission?.success(results.firstOrNull() == PackageManager.PERMISSION_GRANTED)
            permission = null
        }
        if (requestCode == CALL_STATE) ListeningService.current?.updateCallMonitoring()
    }

    @Deprecated("FlutterActivity uses the platform activity result callback.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != EXPORT) return
        val result = export ?: return
        export = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            result.success(false)
            return
        }
        val information = JSONObject(snapshot()).toString(2)
        Thread {
            val success = runCatching {
                contentResolver.openOutputStream(uri)?.bufferedWriter()?.use { it.write(information) }
                    ?: error("No output stream")
            }.isSuccess
            handler.post {
                if (success) result.success(true) else result.error("exportFailed", null, null)
            }
        }.start()
    }

    companion object {
        private const val MIC = 41
        private const val EXPORT = 42
        private const val CALL_STATE = 44
    }
}
