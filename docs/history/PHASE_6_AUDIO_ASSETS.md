# Phase 6 audio asset gap

The original asset gap has been resolved by locally synthesized RareRoll audio. See [the generated assets and integration report](PHASE_6_PROCEDURAL_AUDIO.md). The following records the original Phase 6 state.

The repository contains card SVGs, bundled game typography and code-painted sprites. It contains **no sound effects, music, audio player dependency or working playback service**. The existing nullable rarity `soundAsset` field is metadata, not playback. No suitable licensed audio source was supplied for Phase 6.

The brief explicitly permits documenting missing assets. No substitute tones were generated or downloaded. No SFX/music playback, music loop or volume slider is claimed. Master, music and SFX controls are omitted because they would have no functional implementation. No unused audio package or parallel settings architecture was added.

## Required asset coverage

| Missing material | Required uses |
| --- | --- |
| Pack and card handling | Manual impact, wrapper opening, card flip, card settling into the corner stack |
| Discoveries | New regular discovery, Epic reveal, Legendary reveal, Special Card discovery |
| Transactions | Card sale, coin receipt, upgrade purchase |
| Interface | Button press, dialog open/close, navigation |
| Background music | A relaxed loop with a clean loop boundary and consistent level |

Delivery needs original or redistribution-compatible source files, authorship/source and license records, modification rights, and decoder-compatible exports for the selected mobile playback implementation. Audio quality and looping must be reviewed by listening before integration.

## Playback contract for asset integration

Playback must be a single application-owned presentation service driven by committed gameplay events and existing reveal timing. It must not generate rewards, delay taps or change reveal eligibility. Short effects need bounded concurrent voices, rapid-tap throttling, automation suppression/coalescing and controlled gain. Priority discoveries must not create an unbounded queue.

Music needs one owner across routes, seamless looping, saved master/music/SFX levels, gain ramps, and explicit foreground/background and audio-interruption behavior. Navigation must not restart the track. Resource disposal, user mute intent, browser autoplay limitations and native audio focus must be tested with the actual chosen player and delivered assets. These are acceptance requirements for later integration, **not implemented playback behavior**.

## Implemented tactile feedback

Optional vibration is functional through Flutter's built-in `HapticFeedback.lightImpact`. It defaults OFF and persists through the existing save system. Central presentation code consumes committed manual/transaction feedback, suppresses automatic/background requests, and permits at most one request in flight with an 80 ms minimum interval. It never awaits a native response in gameplay and catches unsupported-platform failures.

Unit/widget tests verify the limiter, pending/error cases, opt-in, background behavior and platform-channel requests. Browser verification covers preference persistence and gameplay with the setting enabled. **Physical Android/iOS vibration, audible output, native audio mixing, music looping and interruption recovery remain unverified.** No emulator was launched.
