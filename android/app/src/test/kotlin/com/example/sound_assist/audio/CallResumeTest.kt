package com.example.sound_assist.audio

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class CallResumeTest {
    @Test fun waitsUntilAllCallsAreIdleAndAndroidReportsNormalMode() {
        val resume = CallResume()
        resume.markInterruption(100)
        resume.observeCellularCall(100)
        assertFalse(resume.mayResume(false, true, true))
        assertFalse(resume.mayResume(true, false, true))
        assertFalse(resume.mayResume(true, true, false))
        assertTrue(resume.mayResume(true, true, true))
    }

    @Test fun idleAndFocusLossAloneCannotStartPlayback() {
        val resume = CallResume()
        resume.observeCellularCall(100)
        assertFalse(resume.mayResume(true, true, true))
        resume.markInterruption(200)
        assertFalse(resume.mayResume(true, true, true))
        resume.observeCellularCall(2_201)
        assertFalse(resume.mayResume(true, true, true))
    }

    @Test fun callSignalShortlyAfterFocusLossStillArmsRecovery() {
        val resume = CallResume()
        resume.markInterruption(100)
        resume.observeCellularCall(140)
        assertTrue(resume.mayResume(true, true, true))
    }

    @Test fun aStopOrDisconnectDisarmsEvenIfMoreCallEventsArrive() {
        val resume = CallResume()
        resume.markInterruption(100)
        resume.observeCellularCall(100)
        resume.clear()
        resume.observeCellularCall(200)
        assertFalse(resume.mayResume(true, true, true))
    }
}
