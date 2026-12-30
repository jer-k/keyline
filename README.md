# Keyline 0.3

An offline iPhone piano trainer for the Casio CT-S300. The sheet music, perspective track and interactive keyboard follow one practice timeline. The app has no accounts, network service, analytics or external package dependencies.

![Five fingers in the native practice screen](Screens/Practice.png)

## Your first session

1. Choose **Foundations → Middle C and the staff**. Find the third pair of black keys from the left on the Casio. Middle C sits just to their left.
2. Tap **Hear it** to follow the first bar. Move through it with the arrows, compare each note on the staff with its highlighted key, and try the notes on the keyboard. Scroll down for the explanation and a question. Answering has no effect on your score.
3. Choose **Practice · First steps**, leave **Learn** selected and tap **Begin practice**. Turn the phone sideways. Play on a MIDI keyboard or tap the keys on screen. Learn waits for every key, including stacked notes.
4. Tap the book while practicing to revisit the explanation. **Resume practice** picks up at the same note. The back arrow leaves the exercise paused. Use the sliders to switch between Ivory and Walnut, fade the track, hide finger numbers or read the staff alone.
5. Try **Listen** to hear the sequence, then **Play** for a timed run. The optional metronome marks quarter notes and accents the first beat. After a run, retry the weakest bar, read the lesson again or move on.

The Foundations tab organizes the material into Finding notes, Feeling the beat, Changing position and Playing together. Lessons include a goal and a book link to the related topic. Try [Beats, bars and note lengths](Screens/Counting.png) for a worked example.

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
- This is simplified practice notation. Rest timing is preserved as time between attacks. Printed rests, beaming, key signatures, repeats, ornaments, pickup measures, multiple voices, changes in tempo or meter and complex enharmonic spellings are not reproduced faithfully. Export an unfolded piano arrangement in a steady meter for best results. The guide uses synthesized tones. Demonstrations follow written note lengths up to eight seconds per note. The Casio produces its own sound for incoming MIDI.
- Very wide pieces can make touch targets small. A physical keyboard is preferable for these scores. Core MIDI listens to all sources, displays one source name and pauses when the last source disconnects.

## Trying the app

**On iPhone.** Open Keyline.xcodeproj in Xcode. Connect the unlocked iPhone with a data cable and approve pairing if prompted. Sign in under Xcode → Settings → Accounts. Select the Keyline target, then choose your Personal Team under Signing & Capabilities. Select your phone as the run destination. Press Command-R and follow any Developer Mode or trust prompts on the phone. Keep the same bundle identifier for future installs if possible.

**On Mac with low overhead.** Double-click Play Keyline.command. It opens a prebuilt app when available. Use the touch keyboard, USB MIDI or typing keys A S D F G H J K L and semicolon for up to ten visible white keys from left to right. Space pauses or resumes. The first four notes of First steps use A S D S. Progress and files are local to each installation.

**On a simulated iPhone.** Double-click Try Keyline on iPhone Simulator.command on this Mac. It reuses an available iPhone or boots one simulator. Press Return in Terminal when finished to shut down a simulator started by the launcher. The launcher checks memory pressure before starting up. Use the built-in piano for this test.

## Validation

Xcode 26.6 built the unsigned device target and the arm64 iOS simulator target. The app targets iOS 17 and newer. Screens/iPhone-library.png shows the simulator launch. Other captures use the shared native views at phone widths on macOS. The long counting screenshot shows the lesson content in a single image.

A physical iPhone and keyboard still need testing. Check portrait and landscape, Files import, audio, interruptions, and the CT-S300 with a data-capable USB connection and suitable phone adapter. Verify that playing middle C advances the first exercise once. Try a chord, then disconnect and reconnect during practice.

## Developer checks

Run from this directory with Apple Command Line Tools and Python 3.

- `scripts/build-mac.sh` compiles, locally signs and verifies the Mac app.
- `scripts/test.sh` generates small original fixtures and checks the practice engine, session flow, file readers and storage. Add `--midi` to send two test notes through a temporary virtual Core MIDI source. Other MIDI listeners may hear them.
- `scripts/render.sh` renders the library, foundations, practice and results at several sizes in .build.
- `swift scripts/Icon.swift` regenerates the 1024-pixel app icon from vector shapes.

The source archive excludes compiled binaries, local progress and test output.
