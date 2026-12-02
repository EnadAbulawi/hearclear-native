package com.example.sound_assist.audio

import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.PI
import kotlin.math.sin

class DspBenchmarkTest {
    @Test fun benchmarkHostDsp() {
        val source = ShortArray(480) { i -> (9000 * sin(2 * PI * i / 61)).toInt().toShort() }
        val block = ShortArray(480)
        for ((name, tuning) in mapOf("Fast" to Tuning(fast = true), "Balanced" to Tuning(),
            "Enhanced clarity" to Tuning(noise = .60, speech = .70, ratio = 2.7))) {
            val dsp = Dsp(48000, tuning)
            repeat(1000) { source.copyInto(block); dsp.process(block, block.size) }
            val timings = LongArray(2000) {
                source.copyInto(block)
                val start = System.nanoTime()
                dsp.process(block, block.size)
                System.nanoTime() - start
            }.sortedArray()
            println("HOST_DSP $name median=${timings[999] / 1000.0} us p95=${timings[1899] / 1000.0} us")
            assertTrue(dsp.outputPeak <= Dsp.PEAK_LIMIT)
        }
    }
}
