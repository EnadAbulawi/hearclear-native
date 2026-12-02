# Architecture

Flutter owns presentation and user settings. Native Android owns microphone capture, DSP, routing, foreground operation, and teardown. Platform channels carry commands, configuration, and low-rate telemetry. PCM remains in preallocated Android-side buffers.

Kotlin AudioRecord and AudioTrack handle PCM capture and playback. The microphone foreground service owns the engine and its wake lock. It requests media audio focus and pauses capture on focus loss. The playback track starts silently, and both actual device IDs must match the selected external output and the built-in microphone before the first audible buffer. Disconnecting the approved output pauses the session and requests a brief vibration. A retained session can resume when Android exposes a unique, matching output. The service keeps the original output approval in memory and always requires a tap to resume capture.

The I/O thread uses nonblocking PCM16 mono reads and writes. It requests the low-latency playback mode, sizes buffers from Android's minimums and tries compatible sample rates. Kotlin DSP handles filtering, dynamics and gain. A final 0.25 full-scale limit applies in every mode. Live settings changes crossfade between bounded DSP chains.

RNNoise uses JNI on a separate worker with a single in-flight frame. It runs on supported 48 kHz sessions with no runtime model download. The audio thread blends aligned dry and denoised frames and uses dry audio if inference fails or misses a deadline. Fast startup or AI bypass at startup avoids the two-frame inference buffer. Changing to or from that buffer requires a restart.

GetX owns Flutter UI state and dependency injection. GetStorage keeps versioned preferences, bounded parameters and named local profiles. Audio status events are limited to roughly three per second while the UI is visible. Android's Storage Access Framework exports a local diagnostics JSON.

The browser reference requests microphone audio with selectable echo cancellation and disables browser noise suppression and AGC. It applies gain before a fixed compressor, followed by high-pass, peaking and shelf filters, and an analyser. Browser and OS policy determine output routing, buffering and lifecycle. Its default destination provides no app-level confirmation of the active output, and the graph has no separate final peak limiter after the filters. The repository lists no license file or license grant. This project implements the concept independently. [Reference repository](https://github.com/tr4is/HearClear)
