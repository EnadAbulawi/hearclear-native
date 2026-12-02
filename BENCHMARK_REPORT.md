# Benchmark report

## Method

Use the same phone, connected output, route volume, and recorded speech stimulus for each application and mode. Capture a synchronized source and acoustic coupler recording, then cross-correlate repeated low-level bursts to measure end-to-end latency. Report median and p95 across runs. Capture underruns and partial writes during a continuous run. Record process CPU and memory after warm-up, Android battery usage over a timed session, and thermal status before and after. For intelligibility, use a level-matched recorded speech corpus, calibrated background noise, and a controlled listener or objective scoring protocol.

| Path | Current evidence |
|---|---|
| HearClear web | Source analysis only. Web Audio chain includes gain, compressor, high-pass, peaking, high-shelf and analyser. |
| Native AudioRecord / AudioTrack | Silent PCM probe passed on the OPPO at four sample rates. Hearing-aid measurements are pending. |
| Oboe / AAudio | Evaluated as an alternate API. No prototype or A/B measurement yet. |
| Fast, Balanced, Enhanced clarity | Host DSP benchmark runs 1,000 warm-up blocks and times 2,000 mono 480-sample blocks at 48 kHz. Host results do not include device I/O or RNNoise. |

RNNoise receives 480 samples at 48 kHz. In the active AI pipeline, dry and cleaned streams are aligned with an additional two frames (20 ms). This is a buffer-derived figure. The application reports AudioTrack queue capacity and processing time separately. Exact capture, Bluetooth, and acoustic delays are pending measurement.

## Measured host DSP

Windows 11, Intel x64 host, Android Studio JDK 25, Debug JVM. These are per-480-sample compute times for synthetic sine input with no device I/O or inference.

| Mode | Median | p95 |
|---|---:|---:|
| Fast | 4.0 µs | 5.9 µs |
| Balanced | 11.5 µs | 16.1 µs |
| Enhanced clarity | 21.1 µs | 30.6 µs |

## Measured OPPO PCM probe

OPPO CPH2217, Android 13, ColorOS 13, arm64. The instrument opened the built-in microphone and a muted default AudioTrack, transferred PCM, checked the real capture route, and verified the capture was unsilenced. Playback received only zeros.

| Sample rate | Capture capacity | Playback capacity | Low-latency mode reported |
|---:|---:|---:|---|
| 16,000 Hz | 3,200 frames | 690 frames | No |
| 24,000 Hz | 4,800 frames | 1,164 frames | No |
| 44,100 Hz | 8,820 frames | 2,127 frames | No |
| 48,000 Hz | 9,600 frames | 2,052 frames | Yes |

The bundled RNNoise worker returned 238 aligned frames from 240 submissions at a 10.28 ms median test cadence. The first two frames are pipeline warm-up. The cadence is the test's spacing between submissions and is not inference time or acoustic latency.

During one release cold launch without a default network, Android reported 511 ms to display the activity. At the idle home screen, `dumpsys meminfo` reported 88,596 KiB PSS and 211,929 KiB RSS. The two `top` samples reported 3.2% and 2.0% process CPU. Active-listening CPU, memory, power, temperature, underruns, and acoustic latency still require a paired-device run.

## Engine and model evaluation

- AudioRecord / AudioTrack expose preferred and routed devices and listeners. This makes it the baseline for route gating. An Oboe comparison needs equivalent route-loss behavior on the intended handset before changing engines. [Android routing API](https://developer.android.com/reference/android/media/AudioRouting) · [Oboe](https://github.com/google/oboe)
- Xiph RNNoise v0.1.1 includes a 48 kHz model in its source release and uses a BSD-3-Clause license. It was selected for offline integration. Model age and measured deadline performance matter for subsequent upgrades. [RNNoise](https://github.com/xiph/rnnoise/tree/v0.1.1)
- WebRTC APM offers noise suppression, gain control, and echo cancellation but brings a broader processing and build stack. DeepFilterNet targets full-band speech enhancement and needs a separate Android footprint and latency evaluation. Both remain candidates if controlled tests establish a benefit. [WebRTC APM](https://webrtc.googlesource.com/src/+/refs/heads/main/modules/audio_processing/g3doc/audio_processing_module.md) · [DeepFilterNet](https://github.com/Rikorose/DeepFilterNet)
