# Safety requirements

Start with low programmed gain, ramp gain, and bound the final digital peak. A digital limit does not establish acoustic output in dB SPL. Verify output using appropriate hearing-aid measurement equipment and qualified hearing-care review before daily use. Run transient or full-scale stimuli on a bench with the hearing aid unworn.

Require explicit output selection and verified built-in input. Mute, flush PCM, and release capture and playback on stop, interruption, or route loss. Android can reroute queued audio before app callbacks arrive, so physical disconnect and speaker-fallback tests are required. Preserve device fitting and hardware protection.

The 0.25 full-scale peak ceiling is approximately −12 dBFS in the app's PCM stream. The volume ceiling in Advanced Audio only reduces the allowed programmed gain. Android media volume, the actual route, and the hearing aid determine acoustic output. Comparison mode retains the digital ceiling and startup ramp.
