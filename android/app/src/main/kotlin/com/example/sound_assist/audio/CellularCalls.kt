package com.example.sound_assist.audio

import android.Manifest
import android.annotation.TargetApi
import android.content.Context
import android.content.pm.PackageManager
import android.telecom.TelecomManager
import android.telephony.SubscriptionManager
import android.telephony.TelephonyCallback
import android.telephony.TelephonyManager

/** All registrations, state reads and callbacks run on the service's main thread. */
@TargetApi(31)
internal class CellularCalls(
    private val context: Context,
    private val changed: () -> Unit,
) {
    private val subscriptions = context.getSystemService(SubscriptionManager::class.java)
    private val telephony = context.getSystemService(TelephonyManager::class.java)
    private val telecom = context.getSystemService(TelecomManager::class.java)
    private val lines = mutableMapOf<Int, Line>()
    private var registered = false
    private var complete = false

    val monitoring get() = complete && hasPermission()
    val active get() = lines.values.any { it.state == TelephonyManager.CALL_STATE_RINGING ||
        it.state == TelephonyManager.CALL_STATE_OFFHOOK }

    private val subscriptionListener = object : SubscriptionManager.OnSubscriptionsChangedListener() {
        override fun onSubscriptionsChanged() {
            if (registered) refreshLines()
        }
    }

    fun start() {
        if (registered || !hasPermission() || subscriptions == null || telephony == null) return
        registered = runCatching {
            subscriptions.addOnSubscriptionsChangedListener(context.mainExecutor, subscriptionListener)
        }.isSuccess
        if (registered) refreshLines()
    }

    fun stop() {
        if (registered) runCatching {
            subscriptions?.removeOnSubscriptionsChangedListener(subscriptionListener)
        }
        registered = false
        complete = false
        lines.values.forEach { it.unregister() }
        lines.clear()
    }

    fun allIdleNow(): Boolean {
        if (!monitoring || active || telecom == null) return false
        return runCatching {
            !telecom.isInCall && subscriptionIds() == lines.keys &&
                lines.values.all { it.manager.callStateForSubscription == TelephonyManager.CALL_STATE_IDLE }
        }.getOrDefault(false)
    }

    fun hasOngoingCallNow(): Boolean =
        hasPermission() && runCatching { telecom?.isInCall == true }.getOrDefault(false)

    private fun hasPermission() =
        context.checkSelfPermission(Manifest.permission.READ_PHONE_STATE) == PackageManager.PERMISSION_GRANTED

    private fun subscriptionIds(): Set<Int> =
        subscriptions?.activeSubscriptionInfoList.orEmpty().map { it.subscriptionId }.toSet()

    private fun refreshLines() {
        val ids = runCatching { subscriptionIds() }.getOrNull()
        if (ids == null) {
            complete = false
            changed()
            return
        }
        (lines.keys - ids).forEach { lines.remove(it)?.unregister() }
        for (id in ids - lines.keys) {
            val manager = telephony?.createForSubscriptionId(id) ?: continue
            val initialState = runCatching { manager.callStateForSubscription }.getOrDefault(-1)
            val line = Line(id, manager, initialState)
            lines[id] = line
            if (runCatching { manager.registerTelephonyCallback(context.mainExecutor, line) }.isFailure) {
                lines.remove(id)
            }
        }
        complete = ids.isNotEmpty() && lines.keys == ids
        changed()
    }

    private inner class Line(
        private val id: Int,
        val manager: TelephonyManager,
        var state: Int,
    ) : TelephonyCallback(), TelephonyCallback.CallStateListener {
        override fun onCallStateChanged(state: Int) {
            if (lines[id] !== this) return
            this.state = state
            changed()
        }

        fun unregister() {
            runCatching { manager.unregisterTelephonyCallback(this) }
        }
    }
}
