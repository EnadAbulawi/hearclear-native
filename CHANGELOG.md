# Changelog

## 1.2.0

- Pause native microphone capture and playback during cellular calls on Android 12 and newer when Phone permission is granted. Use audio mode and focus as additional signals.
- Show when listening is paused during a call and when the service is checking the hearing-aid route after the call.
- Resume automatically only for a previously active session after the calls end, audio mode returns to normal, and Android confirms the approved Starkey output. A disconnect or manual stop prevents automatic resume.

## 1.1.1

- Default to Arabic and remembering the preferred output for new settings. Existing language and output preferences carry over.

## 1.1.0

- Pause and release microphone capture after interruptions. Resume with one tap from the app or notification after the approved route is available.
- Vibrate once when the selected output disconnects. Verify device identity and preserve mute when resuming the session.
- Show Android battery optimization status and shortcuts to Android battery settings and OPPO's app information screen.

## 1.0.0

- Added Android-native live audio, route selection and verification, digital peak limiting and emergency mute.
- Added adjustable DSP, offline RNNoise, listening modes and presets.
- Added a microphone foreground service with notification controls.
- Added Arabic and English screens, local hearing profiles, theming, and diagnostics export.
