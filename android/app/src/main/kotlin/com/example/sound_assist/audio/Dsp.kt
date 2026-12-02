package com.example.sound_assist.audio

import kotlin.math.*

data class Tuning(
    val level: Double = 0.15,
    val noise: Double = 0.30,
    val speech: Double = 0.35,
    val bass: Double = 0.0,
    val mid: Double = 0.0,
    val treble: Double = 0.0,
    val bandwidth: Double = 1.0,
    val threshold: Double = -22.0,
    val ratio: Double = 2.0,
    val attack: Double = 12.0,
    val release: Double = 180.0,
    val automaticGain: Boolean = false,
    val bypass: Boolean = false,
    val fast: Boolean = false,
    val lowPass: Boolean = true,
    val ai: Double = 0.0,
    val gainLimit: Double = 1.0,
) {
    companion object {
        fun from(values: Map<*, *>): Tuning {
            fun bounded(key: String, fallback: Double, low: Double, high: Double): Double =
                (values[key] as? Number)?.toDouble()?.takeIf { it.isFinite() }
                    ?.coerceIn(low, high) ?: fallback

            return Tuning(
                bounded("level", .15, 0.0, 1.0), bounded("noise", .30, 0.0, 1.0),
                bounded("speech", .35, 0.0, 1.0), bounded("bass", 0.0, -9.0, 6.0),
                bounded("mid", 0.0, -9.0, 6.0), bounded("treble", 0.0, -9.0, 6.0),
                bounded("bandwidth", 1.0, .5, 2.0), bounded("threshold", -22.0, -36.0, -8.0),
                bounded("ratio", 2.0, 1.0, 4.0), bounded("attack", 12.0, 4.0, 50.0),
                bounded("release", 180.0, 60.0, 400.0),
                values["automaticGain"] == true, values["bypass"] == true,
                values["mode"] == "fast", values["lowPass"] != false, bounded("ai", 0.0, 0.0, 1.0),
                bounded("gainLimit", 1.0, .15, 1.0),
            )
        }
    }
}

internal class Biquad(b: DoubleArray, a: DoubleArray) {
    private val b0 = b[0] / a[0]
    private val b1 = b[1] / a[0]
    private val b2 = b[2] / a[0]
    private val a1 = a[1] / a[0]
    private val a2 = a[2] / a[0]
    private var z1 = 0.0
    private var z2 = 0.0

    fun step(x: Double): Double {
        val y = b0 * x + z1
        z1 = b1 * x - a1 * y + z2
        z2 = b2 * x - a2 * y
        return y
    }

    companion object {
        fun peak(rate: Int, frequency: Double, gain: Double, q: Double): Biquad {
            val w = 2 * PI * frequency / rate
            val alpha = sin(w) / (2 * q)
            val amplitude = 10.0.pow(gain / 40.0)
            return Biquad(
                doubleArrayOf(1 + alpha * amplitude, -2 * cos(w), 1 - alpha * amplitude),
                doubleArrayOf(1 + alpha / amplitude, -2 * cos(w), 1 - alpha / amplitude)
            )
        }
    }
}

class Dsp(private val rate: Int, val tuning: Tuning) {
    private val highPass = exp(-2 * PI * 95.0 / rate)
    private val lowPass = 1 - exp(-2 * PI * min(9000.0, rate * .40) / rate)
    private val bass = Biquad.peak(rate, 280.0, tuning.bass, tuning.bandwidth)
    private val mid = Biquad.peak(rate, 1200.0, tuning.mid, tuning.bandwidth)
    private val speech = Biquad.peak(rate, 2300.0, 4 * tuning.speech, .8)
    private val treble = Biquad.peak(rate, 3800.0, tuning.treble, tuning.bandwidth)
    private val attack = smooth(tuning.attack)
    private val release = smooth(tuning.release)
    private val gainSlew = smooth(110.0)
    private val gateAttack = smooth(8.0)
    private val floorSlew = smooth(850.0)
    private val agcSlew = smooth(900.0)
    private val threshold = 10.0.pow(tuning.threshold / 20.0)
    private val compressorPower = 1.0 - 1.0 / tuning.ratio
    private var previousInput = 0.0
    private var high = 0.0
    private var low = 0.0
    private var envelope = 0.0
    private var floor = .0025
    private var gate = 1.0
    private var agc = 1.0
    private var gain = 0.0
    private var previous: Dsp? = null
    private var crossfade = 0
    private val fadeLength = max(1, rate * 30 / 1000)
    private var wet = 0.0
    val transitioning get() = previous != null
    var inputPeak = 0.0
        private set
    var outputPeak = 0.0
        private set
    var limited = 0L
        private set
    var clipped = 0L
        private set

    private fun smooth(milliseconds: Double) = 1 - exp(-1000.0 / (rate * milliseconds))

    fun rampFromSilence() {
        gain = 0.0
        previous?.gain = 0.0
    }

    fun replace(old: Dsp) {
        previous = old
        crossfade = 0
        gain = old.gain
        wet = old.wet
    }

    fun process(samples: ShortArray, size: Int, clean: FloatArray? = null, aiMix: Double = 0.0) {
        inputPeak = 0.0
        outputPeak = 0.0
        for (i in 0 until size) {
            val raw = samples[i].toInt()
            if (raw == 32767 || raw == -32768) clipped++
            val input = raw / 32768.0
            inputPeak = max(inputPeak, abs(input))
            wet += (aiMix - wet) * gateAttack
            val processed = if (clean == null) input else clean[i] / 32768.0
            val value = if (processed.isFinite()) input + (processed - input) * wet else input
            val next = step(value)
            val old = previous
            val output = if (old == null) next else {
                crossfade++
                val fraction = crossfade.toDouble() / fadeLength
                val before = old.step(value)
                if (crossfade >= fadeLength) previous = null
                before + (next - before) * fraction
            }
            outputPeak = max(outputPeak, abs(output))
            samples[i] = (output * 32767).roundToInt().toShort()
        }
    }

    internal fun step(input: Double): Double {
        val x = if (input.isFinite()) input.coerceIn(-1.0, 1.0) else 0.0
        high = highPass * (high + x - previousInput)
        previousInput = x
        var y = high
        if (!tuning.bypass && !tuning.fast) {
            low += lowPass * (y - low)
            y = treble.step(speech.step(mid.step(bass.step(if (tuning.lowPass) low else y))))
            val magnitude = abs(y)
            envelope += (magnitude - envelope) * if (magnitude > envelope) attack else release
            if (envelope < floor * 2.2) floor += (envelope.coerceIn(.001, .018) - floor) * floorSlew
            val open = ((envelope / floor - 1.0) / 2.0).coerceIn(0.0, 1.0)
            val targetGate = 1.0 - tuning.noise * .66 * (1.0 - open)
            gate += (targetGate - gate) * if (targetGate > gate) gateAttack else release
            val compression = if (envelope > threshold && compressorPower > 0)
                (threshold / envelope).pow(compressorPower) else 1.0
            val targetAgc = if (tuning.automaticGain && envelope > floor * 3)
                (.05 / envelope).coerceIn(.65, 1.35) else 1.0
            agc += (targetAgc - agc) * agcSlew
            y *= gate * compression * agc
        }
        gain += (tuning.level * tuning.gainLimit * 1.35 - gain) * gainSlew
        val output = y * gain
        if (abs(output) > PEAK_LIMIT) limited++
        return output.coerceIn(-PEAK_LIMIT, PEAK_LIMIT)
    }

    companion object {
        const val PEAK_LIMIT = .25
    }
}
