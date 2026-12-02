# Hardware compatibility

ADB found an OPPO CPH2217 with Android 13, ColorOS V13.0.0, and arm64-v8a support. The initial Android audio dump did not show HEARING_AID, BLE_HEADSET, or Starkey. The reported successful browser session is preliminary evidence. Runtime route verification and physical playback remain necessary. Android's hearing aid device type exposes an operating-system route. It does not identify the model or prove the exact transport. [Android ASHA specification](https://source.android.com/docs/core/connect/bluetooth/asha) · [Starkey compatibility](https://www.starkey.com/compatibility)

ColorOS 13 offers battery and power-saving controls. Test a locked screen under the user's actual power settings. [OPPO ColorOS 13.1 manual](https://s3.eu-west-3.amazonaws.com/par-sow-cms-oppo-com/cms/userManual/manual/408f04a9-3000-40a8-89b2-4fcdb87db135/ColorOS%2013.1%20User%20Manual_en-US_Final.pdf)

## Paired-device validation

1. Pair the Starkey in Android and check that HearClear Native lists it under **Devices**. Record the Android-reported type and actual selected output.
2. Start at low phone and hearing-aid volume with the aid unworn. Verify the built-in microphone route and use an acoustic coupler to confirm the physical output, peak level, and latency.
3. Check mute, stop, lock-screen operation, notification pause/resume, calls, and unplug or Bluetooth disconnects. Monitor the phone speaker during disconnects. Confirm the phone vibrates once on disconnect, and verify no capture resumes until the user taps Resume after reconnecting the approved device.
4. Repeat in each listening mode, with Wi-Fi and mobile data off, and through a long session. Record underruns, CPU, memory, battery usage and temperature. Restore network settings after the test.
5. Have a qualified hearing-care professional review the measured acoustic output before daily wear.
