# Known limitations

- Starkey streaming, audible route-loss transients, lock-screen continuity and interruption behavior need validation with the paired hardware.
- Android can change a hardware route before an app callback arrives. The app verifies actual routes and mutes, pauses, and flushes the track when it detects a change. Speaker fallback still needs physical testing on this handset.
- Resuming after reconnection requires a tap. An output without a reliable Android Bluetooth address must be selected again if it disconnects. Preset and profile choices are listening preferences.
- Android battery exemptions and ColorOS background settings reduce the chance of interruption. Process termination, force-stop and reboot end the session.
- The engine uses mono PCM. Per-ear controls and audiogram entry are deferred pending route-capability and hearing-care requirements.
- RNNoise requires 48 kHz. Enabling the AI path or changing between its buffer and the shorter Fast path requires a new listening session. A missed inference uses delayed dry audio. No speaker isolation or own-voice removal is claimed.
- DSP metering excludes hearing-aid acoustics. Android does not expose hearing-aid battery information through the interfaces used here.
- The testing APK uses a debug signing key. Oboe comparison, long-duration power and thermal measurements, resampling overhead and acoustic tests remain open.
