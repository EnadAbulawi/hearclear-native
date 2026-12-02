package com.example.sound_assist.audio

import org.junit.Assert.*
import org.junit.Test

class OutputIdentityTest {
    @Test fun reconnectRequiresSameAddressAndType() {
        val approved = OutputIdentity(12, 23, "11:22:33:44:55:66")
        assertTrue(approved.matches(approved.copy(id = 17), disconnected = true))
        assertFalse(approved.matches(approved.copy(address = "11:22:33:44:55:77"), disconnected = true))
        assertFalse(approved.matches(approved.copy(type = 8), disconnected = true))
    }

    @Test fun addresslessOutputCannotBeApprovedAgainByPortIdAfterDisconnect() {
        val approved = OutputIdentity(12, 4, "")
        assertTrue(approved.matches(approved, disconnected = false))
        assertFalse(approved.matches(approved.copy(id = 17), disconnected = false))
        assertFalse(approved.matches(approved, disconnected = true))
    }
}
