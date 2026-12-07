# wgec-resolve-scripts

DaVinci Resolve Studio external-scripting (Lua) scripts that I use to set up the **WHERE GOOD AND EVIL COLLIDE** (WGEC) video work: a layered 2D stack, Fusion 3D layer setup for Promo 1, overlay tracks, and the render and still-export helpers that go with them.

**Built with my Grok Bot crew, which I designed and direct.** The visuals themselves are generated in Grok Imagine; these scripts are the Resolve side of the pipeline.

## What it does

| Folder | What's in it |
|---|---|
| `scripts/project/` | Builds a new 3-track 2D layer stack (storm clouds / midfield / demon) in an existing project. |
| `scripts/fusion3d/` | Promo 1 Fusion 3D setup: one 3D comp per layer (ImagePlane3D, Camera3D, Merge3D, Renderer3D) at different Z depths, with a slow, eased lateral camera truck that loops. Plus keyframe fix, preview render, and check-still export. |
| `scripts/tracks/` | Adds two overlay tracks (for example a logo and a signature) above an existing timeline, with a dry-run mode and an automatic backup timeline. |
| `tools/` | `run-with-fuscript.ps1`, a small PowerShell wrapper that runs one script against the Resolve that is already open. |

## Requirements

- DaVinci Resolve **Studio** (external scripting is not available in the free version). All scripts were run on Studio **21.1.1.10**, on Windows.
- In Resolve: **Preferences > System > General > External scripting using = Local**.
- The scripts assume 1920x1080, 24 fps, 360-frame (15 s) timelines, because that is what my project uses. Change the numbers if yours differ.

## How to use

1. Open Resolve and open the project the script is meant for.
2. Open the script in a text editor and fill in the **EDIT THESE** block at the top (folders, project and timeline names). Each script stops with a clear message if you forgot.
3. Copy the script to a folder whose path has **no spaces**. `fuscript` splits the path on spaces and will load the wrong file.
4. Run it from PowerShell:

   ```powershell
   powershell -NoProfile -File tools\run-with-fuscript.ps1 -Script <folder-without-spaces>\build-2d-layer-stack.lua
   ```

   or directly:

   ```powershell
   & "$env:ProgramFiles\Blackmagic Design\DaVinci Resolve\fuscript.exe" -l lua <folder-without-spaces>\build-2d-layer-stack.lua
   ```

The scripts do not need to be installed anywhere. Running them from Resolve's own **Workspace > Scripts** menu (by putting them in Resolve's Scripts folder) is the standard route, but I have not tried these scripts that way.

Every script that writes to the project checks the project or timeline name first and aborts instead of guessing. None of them delete anything.

## Status of each script

"Proven" means I ran it on my own PC against Resolve Studio 21.1.1.10 and checked the result. Paths and names were turned into settings at the top of each file for publishing; the logic is what ran. I have **not** re-run any of them on Resolve 21.2.1 yet.

| Script | Status | What I checked |
|---|---|---|
| `scripts/project/build-2d-layer-stack.lua` | **Proven** | Created the 3-track timeline, set Alpha mode to Straight, and exported a check still at frame 180 showing all three layers. Needs the storm and midfield clips already in a media-pool bin (it imports only the demon clip). |
| `scripts/fusion3d/promo1-3d-build.lua` | **Proven** | Built the three Fusion 3D comps on my Promo 1 timeline, then rendered a 360-frame 1080p24 preview that I reviewed on my big screen. Each clip must start with a clean Fusion comp (MediaIn1 and MediaOut1 only); the script aborts otherwise. It also builds an optional fog plane; I turned the fog off in my preview. |
| `scripts/fusion3d/promo1-3d-fixkeys.lua` | **Proven** (same session as the build; no separate log kept) | Re-keys the camera truck with flat, eased Bezier handles so the move eases at both ends and loops. Run it after the build script. |
| `scripts/fusion3d/promo1-3d-render-preview.lua` | **Proven** | Produced the 1080p24 H.264 preview MP4. |
| `scripts/fusion3d/promo1-3d-export-check-stills.lua` | **Proven** | Exported PNG stills at frames 0, 1, 180 and 359. |
| `scripts/fusion3d/promo1-3d-solo-layer-stills.lua` | **Proven** | Soloed each track in turn, exported stills at frames 0 and 180, then re-enabled all tracks. |
| `scripts/tracks/add-overlay-tracks.lua` | **Proven** (dry run and apply) | Added two overlay tracks to my Promo 1 timeline at 75% opacity, with a backup timeline and a read-back. Resolve imported each still as a 5-second clip, so the script chains clips to cover the whole timeline. |
| `tools/run-with-fuscript.ps1` | **Proven in its original form** | The `fuscript` call is what I used for every run above. The space-in-path check was added afterward and is untested. |

## Known limits

- These are tuned to my Promo 1 project (timeline length, layer order, camera travel). Treat them as working examples, not a general toolkit.
- The 3D comps assume the three layers are RGBA clips with straight alpha.
- Resolve's scripting API changes between versions. Test on a copy of your project first.

## Credit

Written by James Ray Mitchell (FATHERTIME), with my Grok Bot crew.

---

© 2026 Circle 7 Media. All rights reserved. This code may not be reused without permission.
