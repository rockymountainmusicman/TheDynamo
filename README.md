# TheDynamo by Umberfield Audio

TheDynamo is one VST3 dynamics plugin with 23 styles: tube vari-mu, optical, FET, diode-bridge and VCA compressors,
broadcast limiters, a modern program compressor, a three-band optical, a twin gate and a transient shaper. Every style
sets its own detector, release behaviour, knee, colour and controls, and the face only shows the knobs that style has.

The same engine (`Source/dsp/DynamoEngine.h`) and face (`Source/DynamoFace.h`) also run inside the Modular DAW editions
(an insert or rack unit) and inside The Workshop, so a setting sounds the same in all three.

The names are Umberfield Audio originals. The styles are modelled on the behaviour of classic hardware types, and no
manufacturer's names, logos or faceplates are used.

## The styles

| # | Style | Engine | In the spirit of |
|---|-------|--------|------------------|
| 1 | Sovereign | Vari-mu tube | A 60s twin-channel variable-mu limiter |
| 2 | Northgate Limiter | FET | A late-60s British desk compressor/limiter |
| 3 | Marlow Bridge | Diode bridge | A 70s British diode-bridge limiter/compressor |
| 4 | Marlow Bridge A | Diode bridge | A later diode-bridge console compressor |
| 5 | Marlow Stereo | Diode bridge | A stereo diode-bridge bus compressor/limiter |
| 6 | Studio Broadcaster | Vari-mu tube | A 40s broadcast tube limiter |
| 7 | Station Limiter | Vari-mu tube | A 50s broadcast tube limiter, pushed |
| 8 | Glow Leveler | Optical | A 60s optical tube leveling amplifier |
| 9 | Glow Leveler Solid | Optical | A 70s solid-state optical leveler |
| 10 | Bolt FET Black | FET | A 70s FET limiting amplifier, later revision |
| 11 | Bolt FET Blue | FET | An early-60s-style FET limiter, more bite |
| 12 | Bolt FET Twin | FET | A stereo FET limiter, cleaner |
| 13 | Snapline VCA | VCA | A late-70s VCA compressor with a VU |
| 14 | Northgate Reissue | FET | A modern take on the British desk limiter |
| 15 | Ridgeline Bus | VCA | A US discrete stereo bus compressor |
| 16 | Distortionist | Modern | A modern do-everything studio compressor |
| 17 | Fat Tape | Modern | A modern tape-warmth processor |
| 18 | Quicksilver | Vari-mu tube | A modern twin-channel variable-mu limiter |
| 19 | Tri-Band Opto | Three-band | A multiband optical mastering compressor |
| 20 | Glow Tube Opto | Optical | A modern tube optical compressor |
| 21 | Crush Bus | VCA | A VCA bus compressor with a crush mode |
| 22 | Twin Gate | Gate/expander | A dual noise gate with key filters |
| 23 | Snap Shaper | Transient shaper | A level-independent transient designer |

## Controls

- **Style**: picks one of the 23, and loads that style's starting settings.
- **Mode keys** (up to 4): the style's own switches, such as ratio buttons, recovery times or knee.
- **AUTO REL**: program-dependent release on styles that have it.
- **Input, Threshold, Ratio, Attack, Release, Output**: shown and named per style.
- **Mix**: parallel compression, dry to wet.
- **Colour**: how much of the style's tube, iron, FET or diode colour is added. It is unity gain at low levels.
- **SC HPF**: sidechain high-pass, so the low end doesn't pump the detector.
- **Link**: stereo link, 0 to 100 percent.
- **Range, Hold**: the gate styles.
- **Attack amount, Sustain amount**: the transient shaper.
- The meters show gain reduction on a VU, plus input and output peak.

## Build

You need CMake 3.22 or later and a C++20 compiler (Visual Studio 2022 on Windows). JUCE 8.0.12 is downloaded during
configure.

```
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --config Release --parallel
ctest --test-dir build -C Release --output-on-failure
```

The plugin is built to `build/TheDynamo_artefacts/Release/VST3/TheDynamo.vst3`. On Windows, copy it to
`C:\Program Files\Common Files\VST3\Umberfield Audio`, or run the installer.

## GitHub build and installer

`.github/workflows/build.yml` builds on Windows and Linux on every push and runs the engine tests (every style turns a loud
signal down, passes a quiet one, shows gain reduction and gives the dry signal at mix 0; plus the gate, duck mode, the
shaper, FET ratios and opto release). On Windows it also builds
`TheDynamo-<version>-Setup.exe` with Inno Setup (`installer/TheDynamo.iss`). The installer puts TheDynamo.vst3 into
the shared VST3 folder. Download it from the run's **TheDynamo-Setup** artifact.

## Installing (Windows, Mac and Linux)

Every push builds all three on GitHub. Open the run under **Actions** and download from its artifacts:

- **TheDynamo-Windows** (from *Build*): run `TheDynamo-Setup.exe`. The VST3 goes to `C:\Program Files\Common Files\VST3\Umberfield Audio`.
  A copy from before the Umberfield Audio folder is removed. The bare VST3 is in the download too.
- **TheDynamo-Mac** (from *Build Mac*): open `TheDynamo-Mac.pkg`, for Intel and Apple Silicon, macOS 11 or later. It installs the VST3, the Audio
  Unit (Logic, GarageBand). It is not signed with an Apple developer account, so the first time macOS
  blocks it: open *System Settings > Privacy & Security* and click *Open Anyway*.
- **TheDynamo-Linux** (from *Build*): unpack `TheDynamo-Linux.tar.gz` and run `./install.sh`. The VST3 goes to `~/.vst3/Umberfield Audio`.
  `./install.sh --uninstall` removes it. Built on Ubuntu 24.04 (needs glibc 2.39 or later).

## Bookends

The strip along the bottom puts the two amplifiers of Umberto's hand-built pedal around the whole plugin: a MOSFET booster with a
fixed 5k resistor in front and a Fetzer Valve JFET stage behind, with a volume knob ahead of the JFET. It is off by default and then a plain wire, so songs
saved before it sound the same. **Volume** at 0 dB is as loud as without Bookends; higher is louder and warmer. Switched on, the
two stages add about one sample of delay (0.02 ms), which is not reported to the host. Factory presets leave the strip as it is.
