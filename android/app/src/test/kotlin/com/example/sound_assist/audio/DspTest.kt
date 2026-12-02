package com.example.sound_assist.audio

import android.media.AudioDeviceInfo as Device
import org.junit.Assert.*
import org.junit.Test
import kotlin.math.*

class DspTest {
    private val rates = intArrayOf(16000, 24000, 44100, 48000)

    @Test fun boundsCorruptSettings() {
        val config = Tuning.from(mapOf("level" to Double.POSITIVE_INFINITY,
            "ratio" to 2000, "bass" to -200, "attack" to Double.NaN))
        assertEquals(.15, config.level, 0.0)
        assertEquals(4.0, config.ratio, 0.0)
        assertEquals(-9.0, config.bass, 0.0)
        assertEquals(12.0, config.attack, 0.0)
    }

    @Test fun silenceAndInvalidSamplesRemainFinite() {
        for (rate in rates) {
            val dsp = Dsp(rate, Tuning())
            repeat(2000) { assertEquals(0.0, dsp.step(0.0), 0.0) }
            assertEquals(0.0, dsp.step(Double.NaN), 0.0)
            assertEquals(0.0, dsp.step(Double.NEGATIVE_INFINITY), 0.0)
        }
    }

    @Test fun bandResponseAndImpulseStability() {
        for (rate in rates) {
            val eq = Biquad.peak(rate, 1200.0, 6.0, 1.0)
            var energy = 0.0
            repeat(rate / 4) { index ->
                val y = eq.step(if (index == 0) 1.0 else 0.0)
                assertTrue(y.isFinite())
                if (index > rate / 8) energy += y * y
            }
            assertTrue(energy < 1e-20)
            var input = 0.0
            var output = 0.0
            repeat(rate / 4) { index ->
                val x = sin(2 * PI * 1200 * index / rate)
                val y = eq.step(x)
                if (index > rate / 8) {
                    input += x * x
                    output += y * y
                }
            }
            assertEquals(6.0, 10 * log10(output / input), .1)
            val fast = Tuning(level = .7, fast = true)
            assertTrue(energy(rate, fast, 25, .03) < energy(rate, fast, 1000, .03) / 9)
        }
    }

    @Test fun gateAndCompressorReduceDifferentSignalRanges() {
        val dry = Tuning(level = .55, lowPass = false, speech = 0.0, noise = 0.0, ratio = 1.0)
        assertTrue(energy(48000, dry.copy(noise = 1.0), 1000, .001) <
            energy(48000, dry, 1000, .001) / 2)
        assertTrue(energy(48000, dry.copy(ratio = 4.0), 1000, .26) <
            energy(48000, dry, 1000, .26) / 2)
    }

    @Test fun limiterRemainsAfterHighGainAndAllBypasses() {
        for (rate in rates) {
            for (tuning in listOf(Tuning(level = 1.0, treble = 6.0, speech = 1.0, ratio = 1.0,
                automaticGain = true), Tuning(level = 1.0, fast = true), Tuning(level = 1.0, bypass = true))) {
                val dsp = Dsp(rate, tuning)
                repeat(rate / 2) { dsp.step(0.0) }
                val transient = dsp.step(1.0)
                assertTrue(abs(transient) <= Dsp.PEAK_LIMIT)
                repeat(rate / 2) { assertTrue(abs(dsp.step(if (it % 2 == 0) 1.0 else -1.0)) <= Dsp.PEAK_LIMIT) }
                assertTrue(dsp.limited > 0)
                dsp.rampFromSilence()
                assertTrue(abs(dsp.step(1.0)) < .01)
                val pcm = shortArrayOf(Short.MAX_VALUE, Short.MIN_VALUE)
                dsp.process(pcm, pcm.size)
                assertEquals(2L, dsp.clipped)
            }
        }
    }

    @Test fun routingPolicyExcludesSpeakerAndSco() {
        assertTrue(Routes.allowed(Device.TYPE_HEARING_AID))
        assertTrue(Routes.allowed(Device.TYPE_BLE_HEADSET))
        assertTrue(Routes.allowed(Device.TYPE_BLUETOOTH_A2DP))
        assertTrue(Routes.allowed(Device.TYPE_WIRED_HEADPHONES))
        assertTrue(Routes.allowed(Device.TYPE_USB_HEADSET))
        assertFalse(Routes.allowed(Device.TYPE_BUILTIN_SPEAKER))
        assertFalse(Routes.allowed(Device.TYPE_BUILTIN_EARPIECE))
        assertFalse(Routes.allowed(Device.TYPE_BLUETOOTH_SCO))
        assertFalse(Routes.allowed(Device.TYPE_UNKNOWN))
    }

    private fun energy(rate: Int, tuning: Tuning, frequency: Int, amplitude: Double): Double {
        val dsp = Dsp(rate, tuning)
        var sum = 0.0
        repeat(rate) { i ->
            val y = dsp.step(amplitude * sin(2 * PI * i * frequency / rate))
            if (i > rate * 3 / 4) sum += y * y
        }
        return sum
    }
}
