# RareRoll procedural audio

Phase 6 now ships 18 original audio files rendered locally. The two scores use 32 bars each, with chord changes, four melodic sections, warm harmonic voices, syncopated bass, light percussion, and short stereo echoes. The Epic cue is a compact minor arpeggio. Legendary adds a longer rising phrase and a low chord. Special Card discovery has its own offset bell melody. No recordings, game samples, downloads, or generation services contributed to the sound.

Run `python tool/generate_audio.py` with NumPy installed to regenerate the WAV files and [measured asset manifest](../../assets/audio/manifest.json). The synthesis uses a fixed seed. The output is 24 kHz, 16-bit PCM, with mono effects and stereo music. Total size is about 12.6 MiB.

| File under assets/audio | Duration |
| --- | ---: |
| sfx/tap_1.wav, tap_2.wav, tap_3.wav, tap_4.wav | 0.075 s each |
| sfx/open.wav | 0.340 s |
| sfx/flip.wav | 0.150 s |
| sfx/stack.wav | 0.120 s |
| sfx/coin.wav | 0.300 s |
| sfx/sell.wav | 0.300 s |
| sfx/button.wav | 0.080 s |
| sfx/upgrade.wav | 0.480 s |
| sfx/discovery.wav | 0.430 s |
| sfx/epic.wav | 0.760 s |
| sfx/legendary.wav | 1.240 s |
| sfx/special.wav | 0.940 s |
| sfx/stage_complete.wav | 1.340 s |
| music/main_menu.wav | 71.111 s |
| music/gameplay.wav | 62.951 s |

The generator checks file sample counts, signal finiteness, and edge discontinuities. Per-file peaks stay at or below −4.88 dBFS. The two tracks match within 0.26 dB RMS. Their final-to-initial sample changes are 0.00579 and 0.00467 of full scale. Tails carry across the loop boundary. The app's gain limits keep the sum of the four possible simultaneous voice peaks below full scale.

One application-owned music player follows the title and gameplay routes. Gameplay tabs, Settings, and popups keep the same track running. Playback begins after interaction to support browsers with autoplay restrictions. Backgrounding pauses music and releases active effects. Settings uses the existing save path for separate gain controls, with 35% music and 65% effects defaults for older saves. The player supports zero volume on either bus.

The Flutter integration uses audioplayers 6.8.1 for bundled local asset playback. [Package documentation](https://pub.dev/packages/audioplayers/versions/6.8.1).

Three reusable effects voices handle taps and interface sounds, card motion, and reward accents. Separate voices let the flip play while the wrapper is still audible. Busy voices drop routine cues. Each voice can briefly retain one higher-priority accent during source setup, expiring it after 180 ms. A completion chooses one discovery cue when several rewards occur together, and automatic packs avoid the manual tap and wrapper sounds. Flip and landing cues follow existing reveal timing when the animation plays. The stage cue is available for a future stage system.

Native device audio focus, hardware output, and loop gap timing are pending device verification. Composed audio files have continuous loop boundaries, but playback timing depends on the platform media backend. PCM retains exact sample lengths at the cost of a larger payload.

Flutter analysis reported no issues. The full Flutter suite passed 157 tests, and 16 focused regressions passed after the final reveal-audio adjustment. Playwright used the Flutter profile build at 412 × 915 in Chromium. It decoded all 18 bundled WAVs, played the title and gameplay tracks in running audio contexts, observed the menu loop wrap, and confirmed the gameplay track played once across tab changes and Settings. Twenty consecutive taps still completed exactly two paid packs. Browser instrumentation measured independent gain changes and verified that both saved levels survived a reload. [Browser results](../qa/phase6/audio-browser-verification.json) and [Settings capture](../qa/phase6/after-audio-settings-412.png).
