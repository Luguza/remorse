# Morse-App: lessons from past mistakes

## Builds

- **Run one Flutter build or test at a time, across all sessions.** `flutter_soloud` holds a
  lock while its build hook runs. A second build waits 5 minutes, then fails with only
  "Failed to compile application for the Web". The real cause is higher up in the log:
  `Could not acquire the lock to ...flutter_soloud\.lock`.
  Check for other Claude sessions and running `dart`/`java` processes first.
- **Do not touch `pubspec.yaml` without need.** Each change recompiles the C++ sound library
  for each target (5 minutes or more). Collect the changes and make them once.
- **Do not put a short time limit on a build.** A 105 s limit killed the sound library compile,
  and all its work was lost. Run builds in the background without a limit.
- **Use hot reload on the phone for design work**, not release builds: `flutter run --debug
  --no-pub -d <device>`. Build a release version only when the user is happy with the change.
- Gradle is limited to 3 GB (`android/gradle.properties`). The PC has 16 GB, and little of it
  is free.
- Flutter is not on PATH: `export PATH="$HOME/develop/flutter/bin:$PATH"`.
- `sdkmanager.bat` splits package names at `;`. Use `cmdline-tools/latest/bin/android.exe`
  with slashes: `sdk install "platforms/android-36"`.

## Shader (`shaders/night.frag`)

- **Never call `pow()` with a base that can be negative.** The result is undefined in GLSL: the
  beam covered only one side and gold light flooded the sea. Use `squared(x)`.
- **Keep factors in `hash()` small.** Large products round differently on the phone chip, and
  the sea got blocks and scratches that did not show on the PC. Check shader changes on the phone.
- Do not vary brightness per grid cell. It shows as square blocks in the bright nebula.
  Use smooth noise.

## Sound on the web

- Start the audio engine at the first key press, not at app start. Browsers mute audio that
  starts before a user gesture.

## Tests

- Load fonts and images in `setUpAll` or `tester.runAsync`. In the fake-async zone of a widget
  test, they hang forever.
- Delete temporary tests when you are done. They break the test run of other sessions.

## Design

- The user rejected flat, geometric effects ("they look like mathematical geometry and not like
  art"), pastel looks ("kindergarden") and tree layouts. The accepted design is the
  lighthouse with a starry sky.
- Dots and dashes must be clear from their marks, not only from the line length.
- Look at the rendered image before you say that a visual change is done.
