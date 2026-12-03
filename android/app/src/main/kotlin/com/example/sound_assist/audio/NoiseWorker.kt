package com.example.sound_assist.audio

import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.locks.LockSupport

/** One frame in flight. Audio never waits for inference. */
internal class NoiseWorker {
    private val state = AtomicInteger(EMPTY)
    private val input = ShortArray(FRAME)
    private val output = FloatArray(FRAME)
    private var workSequence = -1L
    private var completedSequence = -1L
    @Volatile private var closing = false
    @Volatile var failed = false
        private set
    private val worker = Thread(::run, "HearClear denoiser").apply { start() }

    fun exchange(source: ShortArray, clean: FloatArray, sequence: Long): Boolean {
        var ready = false
        if (state.get() == DONE) {
            if (completedSequence == sequence - 1) {
                output.copyInto(clean)
                ready = true
            }
            state.set(EMPTY)
        }
        if (!failed && state.get() == EMPTY) {
            source.copyInto(input)
            workSequence = sequence
            state.set(WORK)
            LockSupport.unpark(worker)
        }
        return ready
    }

    fun close() {
        closing = true
        LockSupport.unpark(worker)
        try {
            worker.join(250)
        } catch (_: InterruptedException) {
            Thread.currentThread().interrupt()
        }
    }

    private fun run() {
        var handle = 0L
        try {
            System.loadLibrary("hearclear_denoise")
            handle = create()
            check(handle != 0L)
            var previous = -2L
            while (!closing) {
                if (state.get() != WORK) {
                    LockSupport.park()
                    continue
                }
                val consecutive = workSequence == previous + 1
                if (!consecutive) {
                    destroy(handle)
                    handle = 0
                    handle = create()
                    check(handle != 0L)
                }
                check(process(handle, input, output))
                completedSequence = if (consecutive) workSequence else -1
                previous = workSequence
                state.set(DONE)
            }
        } catch (_: Exception) {
            failed = true
        } catch (_: LinkageError) {
            failed = true
        } finally {
            if (handle != 0L) destroy(handle)
            input.fill(0)
            output.fill(0f)
        }
    }

    private external fun create(): Long
    private external fun destroy(handle: Long)
    private external fun process(handle: Long, audio: ShortArray, result: FloatArray): Boolean

    companion object {
        const val FRAME = 480
        private const val EMPTY = 0
        private const val WORK = 1
        private const val DONE = 2
    }
}
