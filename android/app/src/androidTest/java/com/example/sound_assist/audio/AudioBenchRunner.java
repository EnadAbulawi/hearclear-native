package com.example.sound_assist.audio;

import android.Manifest;
import android.app.Activity;
import android.app.Instrumentation;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.media.AudioAttributes;
import android.media.AudioDeviceInfo;
import android.media.AudioFormat;
import android.media.AudioManager;
import android.media.AudioRecord;
import android.media.AudioTrack;
import android.media.MediaRecorder;
import android.os.Bundle;
import dev.flutter.plugins.integration_test.IntegrationTestPlugin;
import java.util.Arrays;
import java.util.Map;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.locks.LockSupport;

/** On-device probe. The sole payload submitted to AudioTrack is digital silence. */
public final class AudioBenchRunner extends Instrumentation {
    private boolean flutterSuite;

    @Override public void onCreate(Bundle arguments) {
        super.onCreate(arguments);
        flutterSuite = arguments != null && "flutter".equals(arguments.getString("suite"));
        start();
    }

    @Override public void onStart() {
        Bundle results = new Bundle();
        try {
            if (flutterSuite) {
                launchApp(getTargetContext());
                Map<String, String> dartResults = IntegrationTestPlugin.testResults.get(45, TimeUnit.SECONDS);
                check(!dartResults.isEmpty(), "No Flutter test results");
                for (Map.Entry<String, String> test : dartResults.entrySet()) {
                    check("success".equals(test.getValue()), test.getKey() + ": " + test.getValue());
                }
                results.putString("flutter", dartResults.toString());
            } else {
                probeDenoiser(results);
                probeQuietStreams(results);
            }
            results.putString("stream", "\nPASS " + results + "\n");
            finish(Activity.RESULT_OK, results);
        } catch (Throwable failure) {
            results.putString("stream", "\nFAIL " + failure + "\n");
            finish(Activity.RESULT_CANCELED, results);
        }
    }

    private static void check(boolean condition, String message) {
        if (!condition) throw new IllegalStateException(message);
    }

    private void probeDenoiser(Bundle results) {
        NoiseWorker worker = new NoiseWorker();
        try {
            short[] input = new short[480];
            float[] output = new float[480];
            long[] timings = new long[240];
            int finiteFrames = 0;
            for (int frame = 0; frame < timings.length; frame++) {
                for (int i = 0; i < input.length; i++) {
                    input[i] = (short) (2500 * Math.sin((frame * 480 + i) * 0.034)
                        + 125 * Math.sin((frame * 480 + i) * 1.17));
                }
                if (worker.exchange(input, output, frame)) {
                    for (float sample : output) check(Float.isFinite(sample), "Nonfinite RNNoise output");
                    finiteFrames++;
                }
                long start = System.nanoTime();
                // Use the same 10 ms cadence as the engine. Report completions, not acoustic latency.
                LockSupport.parkNanos(10_000_000);
                timings[frame] = System.nanoTime() - start;
                check(!worker.getFailed(), "RNNoise model or JNI unavailable");
            }
            check(finiteFrames > 0, "No aligned RNNoise result arrived");
            Arrays.sort(timings);
            results.putInt("rnnoiseReadyFrames", finiteFrames);
            results.putInt("rnnoiseFramesSent", timings.length);
            results.putDouble("probeMedianCadenceMs", timings[timings.length / 2] / 1e6);
        } finally {
            worker.close();
        }
    }

    private void probeQuietStreams(Bundle results) {
        Context context = getTargetContext();
        if (context.checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            results.putString("pcm", "skipped: microphone permission has not been granted");
            return;
        }
        launchApp(context);
        AudioManager manager = context.getSystemService(AudioManager.class);
        AudioDeviceInfo phoneMic = Routes.INSTANCE.phoneMic(manager);
        check(phoneMic != null, "No built-in microphone");
        final int pcm = AudioFormat.ENCODING_PCM_16BIT;
        final int inputMask = AudioFormat.CHANNEL_IN_MONO;
        final int outputMask = AudioFormat.CHANNEL_OUT_MONO;
        int success = 0;
        for (int rate : new int[] {16000, 24000, 44100, 48000}) {
            int inBytes = AudioRecord.getMinBufferSize(rate, inputMask, pcm);
            int outBytes = AudioTrack.getMinBufferSize(rate, outputMask, pcm);
            if (inBytes <= 0 || outBytes <= 0) continue;
            AudioRecord mic = null;
            AudioTrack track = null;
            try {
                mic = new AudioRecord.Builder().setAudioSource(MediaRecorder.AudioSource.MIC)
                    .setAudioFormat(format(rate, inputMask)).setBufferSizeInBytes(inBytes).build();
                track = new AudioTrack.Builder().setAudioAttributes(new AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build()).setAudioFormat(format(rate, outputMask)).setBufferSizeInBytes(outBytes)
                    .setTransferMode(AudioTrack.MODE_STREAM)
                    .setPerformanceMode(AudioTrack.PERFORMANCE_MODE_LOW_LATENCY).build();
                check(mic.setPreferredDevice(phoneMic), "Microphone preference rejected");
                check(track.setVolume(0f) == AudioTrack.SUCCESS, "Track mute rejected");
                track.play();
                mic.startRecording();
                short[] samples = new short[rate / 100];
                short[] silence = new short[samples.length];
                int received = 0;
                int sent = 0;
                long deadline = System.nanoTime() + 700_000_000L;
                while (System.nanoTime() < deadline && (received < samples.length || sent < samples.length)) {
                    int read = mic.read(samples, 0, samples.length, AudioRecord.READ_NON_BLOCKING);
                    int written = track.write(silence, 0, silence.length, AudioTrack.WRITE_NON_BLOCKING);
                    check(read >= 0 && written >= 0, "PCM transfer failed");
                    received += read;
                    sent += written;
                    if (read == 0) LockSupport.parkNanos(1_000_000);
                }
                Arrays.fill(samples, (short) 0);
                check(received >= samples.length && sent >= silence.length, "PCM transfer timed out");
                check(mic.getRoutedDevice() != null && mic.getRoutedDevice().getId() == phoneMic.getId(),
                    "Actual capture route differs from the selected phone microphone");
                check(mic.getActiveRecordingConfiguration() != null &&
                    !mic.getActiveRecordingConfiguration().isClientSilenced(), "Android silenced the recorded stream");
                results.putString("pcm" + rate, mic.getSampleRate() + " Hz capture, " +
                    track.getSampleRate() + " Hz playback; in=" + mic.getBufferSizeInFrames() +
                    " frames, out=" + track.getBufferSizeInFrames() + " frames; mode=" +
                    track.getPerformanceMode());
                success++;
            } finally {
                if (mic != null) mic.release();
                if (track != null) track.release();
            }
        }
        check(success > 0, "No tested sample rate could open both streams");
    }

    private static AudioFormat format(int rate, int mask) {
        return new AudioFormat.Builder().setSampleRate(rate).setChannelMask(mask)
            .setEncoding(AudioFormat.ENCODING_PCM_16BIT).build();
    }

    private void launchApp(Context context) {
        startActivitySync(new Intent(context, com.example.sound_assist.MainActivity.class)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
        waitForIdleSync();
    }
}
