# Keyline 0.2

An offline iPhone piano trainer for the Casio CT-S300. The sheet music, perspective track and interactive keyboard follow one practice timeline. The app has no accounts, network service, analytics or external package dependencies.

![Five fingers in the native practice screen](Screens/Practice.png)

## Start here

1. Open **Five fingers**, leave **Learn** selected and tap **Begin practice**. Turn the phone sideways for more room. Place your right thumb on middle C, just left of the central pair of black keys.
2. Play on a connected MIDI instrument or tap the keys at the bottom. In Learn, the next note waits for you. For stacked notes, play every key in the group.
3. Tap the sliders to switch between Ivory and Walnut, fade the falling notes, hide finger numbers or move to Staff only. Tap Resume to continue in place. The tempo control changes speed without restarting.
4. Try **Listen** to hear the sequence, then **Play** for a count-in and a timed run. The optional metronome marks quarter notes and accents the first beat. After a run you can retry the weakest bar, repeat the full piece or move to the next lesson.

The 12 original studies cover stepwise reading, intervals, rhythmic values, an octave, bass clef, chords and hands together. **Generate a sight-reading drill** gives you a new four-bar right-hand pattern.

## Using your own scores

Choose **My music → Import from Files** or the plus button. One selection can contain several files. The app stores compressed practice data in the app’s own Application Support/Keyline directory. Original files stay in place. Keep those originals if you plan to reinstall the app. Removing a piece removes its local score and per-piece records. Aggregate practice counts remain.

- Prefer partwise MusicXML (.musicxml, .xml) or compressed MusicXML (.mxl) for hand assignments and fingering. Stored and deflated MXL archives are supported. Simple ties merge into a single attack.
- Standard MIDI types 0 and 1 with ticks per quarter note are supported. Channel 10 drums are skipped. A part picker appears when multiple tracks contain notes. The MIDI hand split is an estimate at middle C. MusicXML uses staff numbers when present and falls back to part and pitch.
- The first tempo becomes the starting speed, adjustable from 30 to 200 quarter notes per minute. Use the hand, part and measure controls to isolate passages. The app warns about pieces extending beyond C2–C7.
- Files and uncompressed MXL scores are limited to 16 MiB and 50,000 note events each. The practice library loads into memory at launch. Large collections have not been profiled on iPhone.

## Scoring and limits

- The app scores note starts. It does not grade releases, sustain pedal, dynamics or exact chord simultaneity in Learn. In Play, a perfect group requires each note within 90 ms. The outer timing window is up to 220 ms, shortened on the late side for closely spaced notes. Wrong notes, retries and misses lower the score.
- Full runs keep separate Learn and Play bests. Partial runs count toward activity without replacing full-piece records. Listen never contributes to scores.
- This is simplified practice notation. Rest timing is preserved as time between attacks. Printed rests, beaming, key signatures, repeats, ornaments, pickup measures, multiple voices, changes in tempo or meter and complex enharmonic spellings are not reproduced faithfully. Export an unfolded piano arrangement in a steady meter for best results. The sound is a short synthesized guide tone. The Casio produces its own sound for incoming MIDI.
- Very wide pieces can make touch targets small. A physical keyboard is preferable for these scores. Core MIDI listens to all sources, displays one source name and pauses when the last source disconnects.

## Build status

The SwiftUI application targets iPhone on iOS 17 or later. The Mac command-line build uses the same lesson engine, UI, storage and MIDI input for development. The screen captures in Screens use native Mac views sized to approximate the available phone display. iOS controls and safe areas may differ.

**iPhone validation is pending.** Full Xcode and an iOS SDK have not been used. When ready, open Keyline.xcodeproj in Xcode, choose the Keyline target, set your personal signing team, and run on your iPhone. Check portrait and landscape, Files import, audio, interruptions, and the CT-S300 with a data-capable USB connection and suitable phone adapter. Verify that playing C4 advances the first exercise exactly once, test a chord, then disconnect and reconnect during practice.

**Optional Mac test.** Double-click Play Keyline.command. It builds the test app if needed. Use the on-screen piano, USB MIDI, or A S D F G H J K L and semicolon for up to ten visible white keys from left to right. Space pauses or resumes.

## Developer checks

Run from this directory with Apple Command Line Tools and Python 3.

- `scripts/build-mac.sh` compiles, locally signs and verifies the Mac app.
- `scripts/test.sh` generates small original fixtures and checks the practice engine, session flow, file readers and storage. Add `--midi` to send two test notes through a temporary virtual Core MIDI source. Other MIDI listeners may hear them.
- `scripts/render.sh` renders nine screen configurations in .build.
- `swift scripts/Icon.swift` regenerates the 1024-pixel app icon from vector shapes.

The source archive excludes compiled binaries, local progress and test output.
