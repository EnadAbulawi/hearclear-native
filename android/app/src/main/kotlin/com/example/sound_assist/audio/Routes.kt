package com.example.sound_assist.audio

import android.media.AudioDeviceInfo as Device
import android.media.AudioManager

internal data class OutputIdentity(val id: Int, val type: Int, val address: String) {
    fun matches(candidate: OutputIdentity, disconnected: Boolean): Boolean {
        if (type != candidate.type) return false
        if (address.isBlank()) return !disconnected && id == candidate.id
        return address == candidate.address
    }
}

internal fun Device.identity() = OutputIdentity(id, type, address.takeIf {
    (type == Device.TYPE_HEARING_AID || type == Device.TYPE_BLE_HEADSET || type == Device.TYPE_BLUETOOTH_A2DP) &&
        it != "00:00:00:00:00:00" && it != "02:00:00:00:00:00"
} ?: "")

internal fun Device.isStarkeyRoute(): Boolean =
    (type == Device.TYPE_HEARING_AID || type == Device.TYPE_BLE_HEADSET) &&
        productName.toString().let {
            it.contains("Starkey", ignoreCase = true) || it.contains("Evolv AI", ignoreCase = true)
        }

object Routes {
    fun outputs(manager: AudioManager): List<Device> =
        manager.getDevices(AudioManager.GET_DEVICES_OUTPUTS).filter { allowed(it.type) }

    fun phoneMic(manager: AudioManager): Device? =
        manager.getDevices(AudioManager.GET_DEVICES_INPUTS)
            .firstOrNull { it.type == Device.TYPE_BUILTIN_MIC }

    // Unknown endpoints, speakers, earpieces, HDMI and SCO are ineligible.
    fun allowed(type: Int): Boolean = when (type) {
        Device.TYPE_HEARING_AID, Device.TYPE_BLE_HEADSET, Device.TYPE_BLUETOOTH_A2DP,
        Device.TYPE_WIRED_HEADPHONES, Device.TYPE_WIRED_HEADSET,
        Device.TYPE_USB_HEADSET, Device.TYPE_USB_DEVICE -> true
        else -> false
    }

    fun describe(device: Device): Map<String, Any> = mapOf(
        "id" to device.id, "name" to device.productName.toString(),
        "type" to when (device.type) {
            Device.TYPE_HEARING_AID -> "hearingAid"
            Device.TYPE_BLE_HEADSET -> "ble"
            Device.TYPE_BLUETOOTH_A2DP -> "a2dp"
            Device.TYPE_WIRED_HEADPHONES, Device.TYPE_WIRED_HEADSET -> "wired"
            Device.TYPE_USB_DEVICE, Device.TYPE_USB_HEADSET -> "usb"
            Device.TYPE_BUILTIN_MIC -> "phoneMic"
            else -> "other"
        },
        "rates" to device.sampleRates.toList(),
    )
}
