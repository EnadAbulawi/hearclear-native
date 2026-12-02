package com.example.sound_assist.audio

import android.app.*
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.*
import android.os.*
import com.example.sound_assist.MainActivity
import com.example.sound_assist.R
import java.util.UUID

class ListeningService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private val audio by lazy { getSystemService(AudioManager::class.java) }
    private val notifications by lazy { getSystemService(NotificationManager::class.java) }
    private var loop: Loopback? = null
    private var selected = -1
    private var deviceName = ""
    private var approvedOutput: OutputIdentity? = null
    private var disconnected = false
    private var resumeMuted = false
    private val resumeToken = UUID.randomUUID().toString()
    private var arabic = false
    private var tuning = Tuning()
    private var focus: AudioFocusRequest? = null
    private var focusGeneration = 0
    private var wakeLock: PowerManager.WakeLock? = null
    private var route: Map<String, Any>? = null
    private var input: Map<String, Any>? = null
    private var mode = "starting"

    private val devices = object : AudioDeviceCallback() {
        override fun onAudioDevicesAdded(added: Array<out AudioDeviceInfo>) {
            if (mode == "paused") refresh()
        }

        override fun onAudioDevicesRemoved(removed: Array<out AudioDeviceInfo>) {
            if (mode == "idle" || approvedOutput == null) return
            if (removed.any { it.id == selected }) {
                outputDisconnected()
            } else if (removed.any { it.id == input?.get("id") }) {
                pause("routeLost")
            } else if (mode == "paused") {
                refresh()
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        current = this
        audio.registerAudioDeviceCallback(devices, handler)
        notifications.createNotificationChannel(
            NotificationChannel(CHANNEL, "Listening · الاستماع", NotificationManager.IMPORTANCE_LOW)
        )
    }

    override fun onBind(intent: Intent?) = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            START -> if (loop == null && selected < 0) {
                selected = intent.getIntExtra("id", -1)
                arabic = intent.getBooleanExtra("arabic", false)
                tuning = pendingTuning
                val device = Routes.outputs(audio).firstOrNull { it.id == selected }
                approvedOutput = device?.identity()
                deviceName = device?.productName?.toString().orEmpty()
                try {
                    startForeground(ID, notification(), ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE)
                    if (device == null) finish("noOutput") else startEngine(device)
                } catch (_: RuntimeException) {
                    finish("backgroundRestricted")
                }
            }
            PAUSE -> pause()
            STOP -> finish()
            else -> finish()
        }
        return START_NOT_STICKY
    }

    private fun startEngine(device: AudioDeviceInfo) {
        if (inCall()) return pause("interrupted")
        val generation = ++focusGeneration
        val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
            .setAudioAttributes(Loopback.ATTRIBUTES)
            .setWillPauseWhenDucked(true)
            .setOnAudioFocusChangeListener({ change ->
                if (change < 0 && focus != null && generation == focusGeneration) pause("interrupted")
            }, handler).build()
        if (audio.requestAudioFocus(request) != AudioManager.AUDIOFOCUS_REQUEST_GRANTED) {
            return pause("interrupted")
        }
        focus = request
        mode = "starting"
        lastError = null
        var engine: Loopback? = null
        engine = Loopback(audio, handler, device, tuning, resumeMuted, { reason ->
            if (loop === engine && mode != "paused" && mode != "idle") {
                when {
                    reason == "routeLost" && Routes.outputs(audio).none { it.id == selected } ->
                        outputDisconnected()
                    reason == "routeLost" || reason == "interrupted" -> pause(reason)
                    else -> finish(reason)
                }
            }
        }, { actualOutput, actualInput ->
            if (loop === engine && mode == "starting") {
                route = Routes.describe(actualOutput)
                input = Routes.describe(actualInput)
                mode = if (resumeMuted) "muted" else "listening"
                refresh()
            }
        })
        loop = engine
        wakeLock = getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "HearClear:Listening")
            .apply { setReferenceCounted(false); acquire() }
        refresh()
        engine.start()
    }

    fun configure(value: Tuning) {
        tuning = value
        loop?.configure(value)
    }

    fun mute(value: Boolean) {
        if (mode == "listening" || mode == "muted") {
            loop?.mute(value)
            resumeMuted = value
            mode = if (value) "muted" else "listening"
            refresh()
        } else if (mode == "starting" && value) {
            finish()
        }
    }

    fun resume() {
        if (mode != "paused") return
        val device = resumableOutput() ?: return
        if (checkSelfPermission(android.Manifest.permission.RECORD_AUDIO) !=
            android.content.pm.PackageManager.PERMISSION_GRANTED) {
            return pause("micDenied")
        }
        // The worker's existing lease serializes teardown and reopening.
        selected = device.id
        approvedOutput = device.identity()
        disconnected = false
        try {
            startEngine(device)
        } catch (_: RuntimeException) {
            finish("backgroundRestricted")
        }
    }

    fun resumeFromNotification(token: String?) {
        if (token == resumeToken) resume()
    }

    private fun refresh() = notifications.notify(ID, notification())

    private fun inCall() = audio.mode == AudioManager.MODE_IN_CALL ||
        audio.mode == AudioManager.MODE_IN_COMMUNICATION

    private fun resumableOutput(outputs: List<AudioDeviceInfo> = Routes.outputs(audio)): AudioDeviceInfo? {
        val approved = approvedOutput ?: return null
        return outputs.singleOrNull { approved.matches(it.identity(), disconnected) }
    }

    private fun pause(reason: String? = null) {
        if (mode == "idle" || (mode == "paused" && reason == null)) return
        lastError = reason
        mode = "paused"
        releaseAudio()
        refresh()
    }

    private fun outputDisconnected() {
        if (disconnected) return refresh()
        disconnected = true
        pause("outputDisconnected")
        runCatching {
            val vibrator = if (Build.VERSION.SDK_INT >= 31) {
                getSystemService(VibratorManager::class.java).defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Vibrator::class.java)
            }
            @Suppress("DEPRECATION")
            vibrator.vibrate(VibrationEffect.createWaveform(longArrayOf(0, 120, 80, 160), -1),
                AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_NOTIFICATION).build())
        }
    }

    private fun releaseAudio() {
        loop?.stop()
        focus?.let { audio.abandonAudioFocusRequest(it) }
        focus = null
        wakeLock?.let { if (it.isHeld) it.release() }
        wakeLock = null
        route = null
        input = null
    }

    fun finish(reason: String? = null) {
        lastError = reason
        pending = false
        mode = "idle"
        releaseAudio()
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    override fun onDestroy() {
        releaseAudio()
        audio.unregisterAudioDeviceCallback(devices)
        if (current === this) current = null
        super.onDestroy()
    }

    private fun local(en: String, ar: String) = if (arabic) ar else en

    private fun notification(): Notification {
        fun action(command: String, title: String): Notification.Action {
            val intent = Intent(this, ListeningService::class.java).setAction(command)
            val pending = PendingIntent.getService(this, command.hashCode(), intent, PendingIntent.FLAG_IMMUTABLE)
            return Notification.Action.Builder(null, title, pending).build()
        }
        val open = PendingIntent.getActivity(this, 1, Intent(this, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
        val title = when (mode) {
            "listening" -> local("Listening", "الاستماع نشط")
            "paused" -> if (lastError == "outputDisconnected" && resumableOutput() == null)
                local("Output disconnected", "انقطع اتصال السماعة")
            else local("Listening paused", "الاستماع متوقف مؤقتًا")
            "muted" -> local("Output muted", "الصوت مكتوم")
            else -> local("Checking audio routes", "جارٍ التحقق من مسار الصوت")
        }
        val builder = Notification.Builder(this, CHANNEL).setSmallIcon(R.drawable.ic_listening)
            .setContentTitle(title).setContentText(deviceName).setContentIntent(open)
            .setOnlyAlertOnce(true).setOngoing(true)
            .addAction(action(STOP, local("Stop", "إيقاف")))
        if (mode == "paused" && resumableOutput() != null) {
            val resume = PendingIntent.getActivity(this, 2,
                Intent(this, MainActivity::class.java).setAction(ACTION_RESUME)
                    .setIdentifier(resumeToken)
                    .putExtra(EXTRA_RESUME_TOKEN, resumeToken),
                PendingIntent.FLAG_IMMUTABLE)
            builder.addAction(Notification.Action.Builder(null, local("Resume", "استئناف"), resume).build())
        }
        if (mode == "listening" || mode == "muted") builder.addAction(action(PAUSE, local("Pause", "تعليق")))
        return builder.build()
    }

    companion object {
        private const val CHANNEL = "listening"
        private const val ID = 31
        private const val START = "start"
        private const val STOP = "stop"
        private const val PAUSE = "pause"
        const val ACTION_RESUME = "com.example.sound_assist.RESUME_LISTENING"
        const val EXTRA_RESUME_TOKEN = "resumeToken"
        private var pending = false
        private var pendingTuning = Tuning()
        private var lastError: String? = null
        var current: ListeningService? = null
            private set

        fun launch(context: Context, routeId: Int, tuning: Tuning, arabic: Boolean) {
            if (pending || current != null) return
            lastError = null
            pending = true
            pendingTuning = tuning
            try {
                context.startForegroundService(Intent(context, ListeningService::class.java)
                    .setAction(START).putExtra("id", routeId).putExtra("arabic", arabic))
            } catch (_: RuntimeException) {
                pending = false
                lastError = "backgroundRestricted"
            }
        }

        fun stop(context: Context) {
            if (current != null) current?.finish() else if (pending) {
                context.stopService(Intent(context, ListeningService::class.java))
                pending = false
            }
        }

        fun snapshot(context: Context): Map<String, Any?> {
            val service = current
            val manager = context.getSystemService(AudioManager::class.java)
            val outputs = Routes.outputs(manager)
            val paused = service?.takeIf { it.mode == "paused" }
            val resumeOutput = paused?.resumableOutput(outputs)
            return mapOf(
                "state" to (service?.mode ?: if (pending) "starting" else "idle"),
                "error" to lastError,
                "outputs" to outputs.map(Routes::describe),
                "resumeReady" to (paused != null && resumeOutput != null && !paused.inCall()),
                "resumeOutputAvailable" to (resumeOutput != null),
                "resumeOutputName" to paused?.deviceName,
                "route" to service?.route,
                "mic" to service?.input,
                "engine" to "AudioRecord / AudioTrack",
                "stats" to if (service?.mode == "listening" || service?.mode == "muted")
                    service.loop?.stats.orEmpty() else emptyMap(),
                "heapBytes" to (Runtime.getRuntime().totalMemory() - Runtime.getRuntime().freeMemory()),
                "cpuTimeMs" to Process.getElapsedCpuTime(),
                "elapsedMs" to SystemClock.elapsedRealtime(),
                "thermalStatus" to context.getSystemService(PowerManager::class.java).currentThermalStatus,
                "phoneBatteryPercent" to context.getSystemService(BatteryManager::class.java)
                    .getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY).takeIf { it in 0..100 },
            )
        }
    }
}
