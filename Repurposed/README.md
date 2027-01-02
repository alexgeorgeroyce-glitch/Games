# Repurposed • Phase 3 — Beyond Containment

[Download the Windows x64 game](https://github.com/alexgeorgeroyce-glitch/Games/raw/refs/heads/repurposed-phase-3/downloads/Repurposed-Phase-3-Windows-x64.zip) · [Controls and field guide](PHASE-3.md)

Extract the ZIP and run Repurposed.exe alongside Repurposed.pck. This public edition uses CC0 motion. Both A-17 escape routes now continue into the North Basin. Press M outside to track locations.

---

# Repurposed • Facility A-17

See [Phase 2](PHASE-2.md) for the infection sequence, asset sources and current validation.

An independent Godot 4.7.2 Compatibility project. This vertical slice is a timed escape through a research facility, loading bay and exterior extraction road. It uses four animated staff characters, a drivable transport and two playable perspectives. Play offline.

## Play

On Windows x64, extract the Windows archive and keep Repurposed.exe beside Repurposed.pck. Run Repurposed.exe, choose New Game and pick a role. The binary is unsigned. Windows and the Iris Plus target hardware still require native verification.

With source, import game/project.godot in Godot 4.7.2 and press F6 with main.tscn open, or F5 to run the project. Wait for first import. The facility is built at runtime. Blender and API accounts are unnecessary for playing or editing the game in Godot. To edit mesh sources, open the matching file in blends/ with Blender 4.3 or later. See PIPELINE.md for the automated setup and asset register.

### Researcher

The wall panel on the left powers up the laptop at the rear right bench. Approach each amber marker and press E. Go through the raised shutter, approach the white transport and press E. Drive straight down the marked lane past the extraction threshold. Your air supply lasts 180 seconds.

### Suture

Track the nearest crew member. Hold E within reach and with a clear line of sight until infection takes hold. Let each conversion finish. Two completed conversions grow your body and let you breach the shutter with E. Q senses the number of staff remaining and boosts speed briefly. Run down the extraction road around the van. The reserve lasts 180 seconds and each capture restores up to 12 seconds.

## Controls

| Input | Action |
| --- | --- |
| Mouse | Look around on foot |
| W A S D | Move or accelerate, reverse and steer |
| Shift / Ctrl | Sprint / crouch as researcher |
| Space | Jump on foot or brake while driving |
| E | Use, enter or leave a stopped transport, hold to absorb as Suture |
| Q | Suture echo and speed boost |
| F | Suit lamp or organism light |
| F3 | Show FPS, engine memory and draw calls |
| F5 / F9 | Save / restore one local session |
| Esc | Pause or return |
| Systems | Master volume, render scale, telemetry and six rebindable keys |

Use Back to store system settings. The session file is under Godot's user data folder in Repurposed/field-session.json. On Windows the parent directory is %APPDATA%/Godot/app_userdata. Loading clears transient effects and vehicle momentum.

## Checks and export

Run from the source archive's Repurposed folder with Godot 4.7.2 on PATH.

```sh
godot --headless --editor --path game --import
godot --headless --path game -s tests/assets.gd
godot --headless --fixed-fps 60 --path game -s tests/session.gd
godot --path game --audio-driver Dummy --resolution 1280x720 -s tests/capture.gd
mkdir -p build
godot --headless --path game --export-release "Windows Desktop" ../build/Repurposed.exe
godot --headless --main-pack "$PWD/build/Repurposed.pck" -s "$PWD/game/tests/packed.gd"
```

Export requires matching official Windows templates. Rendering requires a display. The test runner uses a separate save slot. See TESTING.md for measured results, scope and outstanding work.
