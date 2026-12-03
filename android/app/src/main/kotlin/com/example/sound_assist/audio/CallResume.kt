package com.example.sound_assist.audio

/** Tracks whether a cellular call interrupted an already running session. */
internal class CallResume {
    private var interruptedAt: Long? = null
    var pending = false
        private set

    fun markInterruption(now: Long) {
        interruptedAt = now
    }

    fun observeCellularCall(now: Long) {
        if (interruptedAt?.let { now - it in 0..2_000 } == true) pending = true
    }

    fun mayResume(cellularIdle: Boolean, normalMode: Boolean, approvedOutput: Boolean): Boolean =
        pending && cellularIdle && normalMode && approvedOutput

    fun clear() {
        interruptedAt = null
        pending = false
    }
}
