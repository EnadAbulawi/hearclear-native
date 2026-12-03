package com.example.sound_assist.audio

import android.media.*
import android.os.Handler
import android.os.Process
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.locks.LockSupport
import kotlin.math.max

internal class AudioFailure(val code: String) : RuntimeException(code)

internal class Loopback(
    private val manager: AudioManager,
    private val handler: Handler,
    private val output: AudioDeviceInfo,
    private val initial: Tuning,
    initiallyMuted: Boolean,
    private val requireStarkey: Boolean,
    private val onFailure: (String) -> Unit,
    private val onRunning: (AudioDeviceInfo, AudioDeviceInfo) -> Unit,
) {
    private val control = Any()
    private val expectedOutput = output.identity()
    @Volatile private var stopped = false
    @Volatile private var muted = initiallyMuted
    @Volatile private var muteGeneration = 0
    @Volatile private var request: Dsp? = null
    @Volatile private var track: AudioTrack? = null
    @Volatile private var recorder: AudioRecord? = null
    @Volatile private var rate = 0
    @Volatile private var tuning = initial
    @Volatile var stats: Map<String, Any> = emptyMap()
        private set
    private val worker = Thread(::run, "HearClear audio")
    val finished get() = !worker.isAlive

    fun start() = worker.start()

    fun configure(value: Tuning) {
        tuning = value
        val currentRate = rate
        if (currentRate > 0) request = Dsp(currentRate, value)
    }

    fun mute(value: Boolean) = synchronized(control) {
        muted = value
        muteGeneration++
        silenceTrack()
        if (!stopped) runCatching { track?.play() }
    }

    fun stop() = synchronized(control) {
        stopped = true
        muted = true
        silenceTrack()
        runCatching { recorder?.stop() }
    }

    private fun silenceTrack() {
        track?.let {
            runCatching { it.setVolume(0f) }
            runCatching { it.pause() }
            runCatching { it.flush() }
        }
    }

    private fun run() {
        var failure: String? = null
        var acquired = false
        try {
            val leaseDeadline = System.nanoTime() + 750_000_000L
            while (!stopped) {
                if (engineLease.compareAndSet(false, true)) {
                    acquired = true
                    break
                }
                if (System.nanoTime() >= leaseDeadline) throw AudioFailure("busy")
                LockSupport.parkNanos(5_000_000)
            }
            if (stopped) return
            val input = Routes.phoneMic(manager) ?: throw AudioFailure("micUnavailable")
            val native = manager.getProperty(AudioManager.PROPERTY_OUTPUT_SAMPLE_RATE)?.toIntOrNull()
            val wantsNoise = initial.ai > 0 && !initial.fast && !initial.bypass
            val candidates = ((if (wantsNoise) listOf(48000) else emptyList()) +
                output.sampleRates.filter { it in 16000..48000 } +
                listOfNotNull(native?.takeIf { it in 16000..48000 }, 48000, 44100, 24000, 16000))
                .distinct()
            val streams = candidates.firstNotNullOfOrNull { open(it, input) }
                ?: throw AudioFailure("initialization")
            synchronized(control) {
                track = streams.player
                recorder = streams.mic
                if (stopped) return
                streams.player.play()
                streams.mic.startRecording()
                if (streams.mic.recordingState != AudioRecord.RECORDSTATE_RECORDING) {
                    throw AudioFailure("micUnavailable")
                }
            }
            rate = streams.rate
            Process.setThreadPriority(Process.THREAD_PRIORITY_AUDIO)
            pump(streams, input)
        } catch (e: AudioFailure) {
            failure = e.code
        } catch (_: SecurityException) {
            failure = "micUnavailable"
        } catch (_: Exception) {
            failure = "initialization"
        } finally {
            val report = !stopped
            stop()
            synchronized(control) {
                runCatching { recorder?.release() }
                runCatching { track?.release() }
                recorder = null
                track = null
            }
            if (acquired) engineLease.set(false)
            if (report && failure != null) handler.post { onFailure(failure) }
        }
    }

    private fun pump(streams: Streams, input: AudioDeviceInfo) {
        val mic = streams.mic
        val player = streams.player
        var dsp = Dsp(rate, tuning)
        val noise = if (rate == 48000 && initial.ai > 0 && !initial.fast && !initial.bypass)
            NoiseWorker() else null
        val buffer = ShortArray(if (noise != null) NoiseWorker.FRAME else max(1, rate / 200))
        val silence = ShortArray(buffer.size)
        val alignedDry = ShortArray(buffer.size)
        val dryPrevious = ShortArray(buffer.size)
        val dryOlder = ShortArray(buffer.size)
        val cleaned = FloatArray(buffer.size)
        val routeListener = AudioRouting.OnRoutingChangedListener {
            val currentRoute = it.routedDevice?.id
            val expected = if (it === player) output.id else input.id
            if (!stopped && currentRoute != null && currentRoute != expected) {
                // During initialization the Android routing callback may precede the other stream.
                if (confirmed) {
                    stop()
                    onFailure("routeLost")
                }
            }
        }
        val recordingCallback = object : AudioManager.AudioRecordingCallback() {
            override fun onRecordingConfigChanged(configs: List<AudioRecordingConfiguration>) {
                if (!stopped && configs.any { it.isClientSilenced }) {
                    stop()
                    onFailure(if (confirmed) "interrupted" else "micUnavailable")
                }
            }
        }
        val deadline = System.nanoTime() + 2_000_000_000L
        var lastStat = System.nanoTime()
        var processing = 0L
        var blocks = 0
        var limited = 0L
        var clipped = 0L
        var dropouts = 0L
        var peakIn = 0.0
        var peakOut = 0.0
        var authorizedGeneration = -1
        var observedGeneration = -1
        var reprimeUntil = 0L
        var noiseMisses = 0L
        var sequence = 0L
        var filled = 0
        var lastRead = System.nanoTime()
        player.addOnRoutingChangedListener(routeListener, handler)
        mic.addOnRoutingChangedListener(routeListener, handler)
        mic.registerAudioRecordingCallback({ action -> handler.post(action) }, recordingCallback)
        try {
            while (!stopped) {
                val read = mic.read(buffer, filled, buffer.size - filled, AudioRecord.READ_NON_BLOCKING)
                if (read < 0) throw AudioFailure("buffer")
                if (read == 0) {
                    if (System.nanoTime() - lastRead > 750_000_000L) throw AudioFailure("micUnavailable")
                    LockSupport.parkNanos(1_000_000)
                    continue
                }
                lastRead = System.nanoTime()
                filled += read
                if (filled < buffer.size) continue
                val count = filled
                filled = 0
                var actualOutput = player.routedDevice
                var actualInput = mic.routedDevice
                if (!confirmed) {
                    if (mic.activeRecordingConfiguration?.isClientSilenced == true) {
                        throw AudioFailure("micUnavailable")
                    }
                    if (actualOutput?.id == output.id && actualOutput.type == output.type &&
                        (!requireStarkey || actualOutput.isStarkeyRoute() &&
                            expectedOutput.matches(actualOutput.identity(), disconnected = false)) &&
                        actualInput?.id == input.id) {
                        confirmed = true
                        val verifiedOut = actualOutput
                        val verifiedIn = actualInput
                        handler.post { onRunning(verifiedOut, verifiedIn) }
                    } else {
                        if (System.nanoTime() >= deadline) throw AudioFailure("unsupportedRoute")
                        synchronized(control) {
                            if (!stopped &&
                                player.write(silence, 0, count, AudioTrack.WRITE_NON_BLOCKING) < 0
                            ) throw AudioFailure("buffer")
                        }
                        continue
                    }
                }
                val replacement = request
                if (replacement != null && replacement !== dsp && !dsp.transitioning) {
                    limited += dsp.limited
                    clipped += dsp.clipped
                    replacement.replace(dsp)
                    dsp = replacement
                }
                val generation = muteGeneration
                if (generation != observedGeneration) {
                    observedGeneration = generation
                    reprimeUntil = System.nanoTime() + 300_000_000
                    dsp.rampFromSilence()
                }

                val start = System.nanoTime()
                val strength = if (dsp.tuning.fast || dsp.tuning.bypass) 0.0 else dsp.tuning.ai
                var ready = false
                val audio = if (noise != null) {
                    ready = noise.exchange(buffer, cleaned, sequence)
                    if (sequence >= 2 && !ready) noiseMisses++
                    sequence++
                    dryOlder.copyInto(alignedDry)
                    dryPrevious.copyInto(dryOlder)
                    buffer.copyInto(dryPrevious)
                    alignedDry
                } else buffer
                dsp.process(audio, count, if (ready) cleaned else null, strength)
                processing += System.nanoTime() - start
                blocks++
                peakIn = max(peakIn, dsp.inputPeak)
                peakOut = max(peakOut, dsp.outputPeak)
                synchronized(control) {
                    if (!stopped) {
                        actualOutput = player.routedDevice
                        actualInput = mic.routedDevice
                        val wrongOutput = actualOutput != null &&
                            (actualOutput.id != output.id || actualOutput.type != output.type)
                        val wrongInput = actualInput != null && actualInput.id != input.id
                        val routesVerified = actualOutput != null && actualInput != null
                        val priming = generation != muteGeneration ||
                            (authorizedGeneration != generation && System.nanoTime() < reprimeUntil)
                        if (wrongOutput || wrongInput || !routesVerified && !priming) {
                            throw AudioFailure("routeLost")
                        }
                        val audible = routesVerified && !muted && generation == muteGeneration
                        if (!routesVerified || generation != muteGeneration) dsp.rampFromSilence()
                        if (audible && authorizedGeneration != generation) {
                            if (player.setVolume(1f) != AudioTrack.SUCCESS) throw AudioFailure("buffer")
                            authorizedGeneration = generation
                        }
                        val written = player.write(
                            if (audible) audio else silence, 0, count, AudioTrack.WRITE_NON_BLOCKING
                        )
                        if (written < 0) throw AudioFailure("buffer")
                        if (written < count) dropouts++
                    }
                }
                val now = System.nanoTime()
                if (now - lastStat >= 250_000_000L) {
                    stats = mapOf(
                        "rate" to rate, "inputFrames" to mic.bufferSizeInFrames,
                        "outputFrames" to player.bufferSizeInFrames, "blockFrames" to buffer.size,
                        "processingUs" to processing / blocks / 1000.0,
                        "queuedCapacityMs" to 1000.0 * player.bufferSizeInFrames / rate,
                        "inputPeak" to peakIn, "outputPeak" to if (muted) 0.0 else peakOut,
                        "underruns" to player.underrunCount, "dropouts" to dropouts,
                        "limited" to (limited + dsp.limited), "clipped" to (clipped + dsp.clipped),
                        "lowLatency" to (player.performanceMode == AudioTrack.PERFORMANCE_MODE_LOW_LATENCY),
                        "noiseMisses" to noiseMisses,
                        "ai" to when {
                            noise?.failed == true -> "failed"
                            strength == 0.0 -> "bypass"
                            noise != null -> "rnnoise"
                            rate != 48000 -> "rateUnsupported"
                            else -> "restartRequired"
                        },
                        "aiBufferMs" to if (noise == null) 0 else 20,
                    )
                    lastStat = now
                    processing = 0
                    blocks = 0
                    peakIn = 0.0
                    peakOut = 0.0
                }
            }
        } finally {
            buffer.fill(0)
            alignedDry.fill(0)
            dryPrevious.fill(0)
            dryOlder.fill(0)
            cleaned.fill(0f)
            noise?.close()
            mic.unregisterAudioRecordingCallback(recordingCallback)
            player.removeOnRoutingChangedListener(routeListener)
            mic.removeOnRoutingChangedListener(routeListener)
        }
    }

    @Volatile private var confirmed = false

    private data class Streams(val rate: Int, val mic: AudioRecord, val player: AudioTrack)

    private fun open(rate: Int, input: AudioDeviceInfo): Streams? {
        val capture = AudioRecord.getMinBufferSize(rate, AudioFormat.CHANNEL_IN_MONO, PCM)
        val playback = AudioTrack.getMinBufferSize(rate, AudioFormat.CHANNEL_OUT_MONO, PCM)
        if (capture <= 0 || playback <= 0) return null
        var mic: AudioRecord? = null
        var player: AudioTrack? = null
        var opened = false
        try {
            mic = AudioRecord.Builder().setAudioSource(MediaRecorder.AudioSource.MIC)
                .setAudioFormat(format(rate, AudioFormat.CHANNEL_IN_MONO))
                .setBufferSizeInBytes(max(capture, rate / 50)).build()
            player = AudioTrack.Builder().setAudioAttributes(ATTRIBUTES)
                .setAudioFormat(format(rate, AudioFormat.CHANNEL_OUT_MONO))
                .setBufferSizeInBytes(max(playback, rate / 50))
                .setTransferMode(AudioTrack.MODE_STREAM)
                .setPerformanceMode(AudioTrack.PERFORMANCE_MODE_LOW_LATENCY).build()
            opened = mic.state == AudioRecord.STATE_INITIALIZED &&
                player.state == AudioTrack.STATE_INITIALIZED &&
                mic.setPreferredDevice(input) && player.setPreferredDevice(output) &&
                player.setVolume(0f) == AudioTrack.SUCCESS
            return if (opened) Streams(rate, mic, player) else null
        } catch (_: IllegalArgumentException) {
            return null
        } catch (_: UnsupportedOperationException) {
            return null
        } finally {
            if (!opened) {
                runCatching { mic?.release() }
                runCatching { player?.release() }
            }
        }
    }

    companion object {
        private const val PCM = AudioFormat.ENCODING_PCM_16BIT
        private val engineLease = AtomicBoolean(false)
        val ATTRIBUTES: AudioAttributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build()

        private fun format(rate: Int, mask: Int) = AudioFormat.Builder()
            .setEncoding(PCM).setSampleRate(rate).setChannelMask(mask).build()
    }
}
