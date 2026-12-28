# A Lighthouse's Remorse & Other Shipwrecks

Learn Morse code as the keeper of a lighthouse.

**[Play it in your browser](https://luguza.github.io/remorse/)**

<img src="preview/practice.gif" width="300" alt="Keying the letter R lights its path through the stars; a ship passes the rock and fires a rocket">

The stars above the lighthouse are a Morse tree. Each dot or dash leads from one
letter to the next, and the beam follows while you key.

## How to play

Press anywhere below the header, or use the space bar. A short press is a dot,
a long press is a dash, and a pause ends the letter.

- **Free:** key whatever you like and read it at the top.
- **Letters** and **Words:** key what is asked. A correct letter guides the ship
  past the rock. A mistake sinks it, and the stars show you the right path.

Stuck? Tap the letter you are asked for to see its code.

The Android version can also key with vibration and the flashlight.

## Build it

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50 or later.

```sh
flutter run -d chrome                 # try it in the browser
flutter build apk --release           # Android app
flutter test                          # tests
```

The first build takes several minutes, because it compiles the sound library.

## How it is made

The sky and the sea are a fragment shader, [`night.frag`](shaders/night.frag).
The Python scripts in [`art/`](art) render the rocks, the waves and the night
sky, and they also compose the lullaby and the sound of the sea. The lullaby is
tuned to the Morse tone, so your keying always fits the music.

The font is [IBM Plex Mono](https://github.com/IBM/plex), under the
[SIL Open Font License](assets/fonts/OFL.txt).
