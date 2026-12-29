# Nocth

Nocth is a small desktop pet for macOS. It is a round robot that lives on top of your windows, reacts to what your Mac is doing, and compresses files you drop on it. It runs as a menu-bar-less app (no Dock icon): the robot is the whole interface.

Requires macOS 15 or later. Built with SwiftPM and SwiftUI, no third-party dependencies.

## Install

```
./build-app.sh
cp -R build/Nocth.app /Applications/
open /Applications/Nocth.app
```

`build-app.sh` runs a release build, assembles `build/Nocth.app`, generates the icon (`AppIcon.icns`, drawn by the app itself) and signs it ad hoc. The signature is local, so macOS may ask again for the Screen Recording permission after every rebuild, and a copy sent to another Mac needs right click, Open the first time.

## How to use it

Double click the robot, or right click it, to open the bubble menu. Dragging moves it, and you can throw it.

Root menu: Weather, Time, Dress up, Timer, Screenshot, Nap, More, Close.

- **Weather / Time:** the robot answers in a speech bubble. Weather comes from Open-Meteo (no key) for the saved city, which you set the first time and can change in More.
- **Dress up:** Surprise (random look), Hat, Costume, No hat, No costume. Hats: party, top, wizard, beanie, crown, santa, chef, propeller. Costumes: cat, bunny, pirate, superhero, astronaut, Bender.
- **Timer:** 5, 15 or 25 minutes, or Pomodoro (25 minutes work, 5 minutes break). The robot announces when time is up.
- **Screenshot:** area, window or screen, using the system `screencapture` tool and your configured screenshot folder. "Copy only" sends it to the clipboard instead of saving a file.
- **Nap:** puts the robot to sleep.
- **More:** City, Stats (bytes saved so far), Quit, and toggles for Looks (rotating outfits), Dance, Perch and Trash orig (move originals to the Trash after compressing).

## Compressing files

Drop one or more files on the robot. A menu offers the actions that make sense for the file type. If you do nothing for 8 seconds, the default action runs.

- **Squish:** recompresses images (JPEG at quality 0.7, HEIC kept as HEIC, also used for images with transparency) and videos (HEVC, up to 1920x1080, mp4). Keeps the result only if it is smaller by a minimum margin.
- **Zip / Unzip:** uses `ditto`.
- **JPEG conversion:** flattens transparency onto white.

Output files get a unique name next to the original. Running totals (bytes saved, files processed) are persisted and shown by Stats.

## What the robot does on its own

Moods: neutral, happy, sad, sleepy, asleep, surprised, curious, busy, dizzy, floating, dancing, stressed.

- **Energy:** drains slowly, so it gets sleepy and then falls asleep. Compressing a file counts as a meal. Interacting wakes it up.
- **Dizzy:** shake it hard enough and it gets dizzy.
- **Parachute:** throw it or drop it from a height and it opens a parachute.
- **Dance:** dances while your Mac is playing audio (CoreAudio, no permission needed). Can be turned off.
- **Perch:** now and then it jumps onto the top edge of another window and follows it. If the window moves away it falls. Can be turned off.
- **Looks:** every few minutes it may change hat and costume by itself. Can be turned off.
- **Sad:** after about 5 minutes without interaction, or when the network has been offline for more than 5 seconds.
- **Stressed:** CPU above 80% for 8 seconds, or a serious thermal state. It names the process using the most CPU.
- **Warnings:** low battery (20% and not charging), low free disk space (under 10 GB, checked every 6 hours).
- **Idle chatter:** a random line every 20 to 45 seconds, depending on time of day, outfit, battery and so on.
- **Away:** if you have been idle for 5 minutes with no audio playing, it goes to sleep.

The probes use only system APIs that need no permissions, except Screenshot, which needs Screen Recording.

## How it works

One borderless, transparent, always-on-top `NSPanel` hosts a SwiftUI view. All the logic lives in a single `Pet` object that ticks 30 times per second.

| File | Role |
|---|---|
| `main.swift` | Entry point and headless command line hooks |
| `AppDelegate.swift` | Creates the panel and the self tests |
| `Pet.swift` | State machine: moods, physics, menus, timers, probes, drop handling, persistence |
| `PetHostingView.swift` | Mouse, drag and file drop handling. Clicks on the menu are hit-tested against chip frames reported by SwiftUI, because the panel never becomes key |
| `PetView.swift` | `TimelineView` that draws the scene plus the speech bubble or menu card |
| `Scene.swift` | Robot plus parachute |
| `Robot.swift` | The robot, drawn as a pure function of time and mood (eyes, mouth, legs, effects) |
| `Outfit.swift` | Hats, costumes and the Bender head |
| `Compressor.swift` | Image, video, zip and unzip |
| `SystemProbe.swift` | Idle time, audio, battery, windows, CPU, free disk, top process |
| `Weather.swift` | Open-Meteo geocoding and forecast |
| `Screenshot.swift` | Wrapper around `screencapture` |
| `Snapshot.swift` | Renders contact sheets and the app icon to PNG |

Physics runs in `Pet.move`: gravity, throw velocity taken from the mouse, wall bounce, parachute trigger, and perching on windows (found by polling `CGWindowListCopyWindowInfo` every 0.25 s). The frame rate adapts: 30 fps when active, 15 when calm, 8 when asleep.

## Persistent settings

Stored in `UserDefaults` under `local.nocth.app`: `hat`, `costume`, `rotateLooks`, `dance`, `perch`, `trashOriginals`, `savedBytes`, `savedFiles`, `city`, `shotClipboard`. They survive rebuilds and moving the app. They can be overridden for a single run from the command line, for example `Nocth -costume none -rotateLooks NO`, which does not touch the saved values.

## Development flags

Run the binary directly (`build/Nocth.app/Contents/MacOS/Nocth` or `.build/release/Nocth`):

| Flag | Effect |
|---|---|
| `--snapshot <png>` | Contact sheet of every mood |
| `--snapshot-outfits <png>` | Contact sheet of every hat and costume |
| `--snapshot-bender <png>` | Every mood with the Bender costume |
| `--snapshot-menu <png>` | The three menu pages |
| `--icon <png>` | The 1024 px app icon |
| `--probe` | Prints the system probes (idle, audio, battery, CPU, disk, permissions) |
| `--compress <files>` | Runs the compressor from the terminal |
| `--weather <city>` | Prints the weather summary |
| `--selftest [file]` | End-to-end test with synthetic mouse events (menu, timer, drop, zip, perch, dance) |
| `--selftest-load` | Watches the mood under real CPU load |

`NOCTH_TIMESCALE=<n>` speeds up the internal clocks for testing.

## Known limits

- **CPU and memory:** about 7% CPU and 50 MB right after launch, 9% with the Bender costume. A copy left open for 15 hours was at 10 to 17% and 155 MB. The memory is retained SwiftUI allocations rather than leaks (the `leaks` tool found about 20 KB), and the cause was not identified. Restarting resets it. Main cost: SwiftUI rebuilds the whole scene on every frame. Options, not done: lower the frame rates, or redraw the robot with a single `Canvas`.
- **Not verified on a real desktop:** the low disk space warning, offline detection, and real screen capture (Screen Recording permission was not available in the test environment). The rest was checked with the self tests and render snapshots.
- **Bender costume:** an earlier attempt to copy the cartoon's proportions did not work at this size, so it is a simplified silver cylinder head with a visor, a grille and a cigar. Hats on top of it were not rendered or checked.
- **Launch at login** is not implemented.

## License

The code and text are MIT licensed (see `LICENSE`). The Bender costume is a fan drawing of a character from Futurama, which belongs to its rights holders; the MIT license does not cover that character.
