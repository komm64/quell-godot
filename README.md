# Quell Godot

Godot binding and demo project for Quell.

**Quell is not a medical device and is not certified against any standard. If
you have photosensitive epilepsy, do not rely on it.** See [Important](#important).

Current developer-alpha package version: `0.4.1-developer-alpha`.

## Links

- Official site: <https://quell.komm64.com>
- Godot Asset Store: <https://store.godotengine.org/asset/komm64/quell/>
- Releases (developer-alpha packages): <https://github.com/komm64/quell-godot/releases>

This repository contains the public Godot demo:

- `QuellFilter` is provided by the native GDExtension (`addons/quell_core_native`).
- `scripts/`, `scenes/` and `shaders/` contain the demo.

The core implementation is intentionally not committed to this repository.

## What changed in 0.4.1

Bug fixes in `QuellFilter`; detection and limiting are unchanged.

- Filtering stays enabled when the node leaves and re-enters the scene tree.
- With several filters at once, the fps cap and vsync are restored to the
  game's own settings when the last one stops.
- On a resize or a RenderingDevice error, the filter keeps the last good output
  instead of showing an unfinished one, and stops submitting after an error.

## What changed in 0.4.0

`QuellFilter` replaces `QuellRuntime`. It runs the same detector and the same
After limiter as Quell Desktop, on Godot's RenderingDevice (Vulkan): on the
test cases, its output frames are bit-identical to Quell Desktop's.

- When nothing is flashing, it aims to leave the picture as it is. When the
  picture would flash too much (by Quell's own reading of the WCAG 2.2 flash
  thresholds), it tries to smooth the change over time to keep it under its own
  limit. It does not always succeed.
- The first few flashes pass by design: suppression starts when the count
  nears the limit, not earlier.

## Try the Demo

The demo needs the native addon, which is not committed here. Get it from a
release:

1. Clone or download this repository.
2. Download `quell-godot-developer-alpha-<version>.zip` from
   [Releases](https://github.com/komm64/quell-godot/releases) and unzip it into
   the repository folder, so that `addons/quell_core_native/` sits next to
   `project.godot`.
3. Open the folder in Godot 4.7 or newer (Windows x86_64, Vulkan) and run it,
   or from a terminal:

```powershell
godot --path .
```

If the addon is missing, the demo shows a notice instead of the pattern.

### What the demo does

The demo opens on a static photosensitivity warning screen (nothing flashes on
start). Hold `Enter` continuously for 3 seconds to start. The synthetic
flashing scene starts with `QuellFilter` **on** and fades in over 1 second:

- `1`-`3`: pattern (luminance flash, red flash, mixed)
- `Space`: turn Quell on/off. Turning Quell off pauses the pattern and asks for
  `Y` to confirm (any other key cancels), and automatically turns Quell back on
  after at most 10 seconds. **Off shows the flashing as it is.**
- `Esc` (or losing window focus): stops immediately, turns Quell back on, and
  returns to the warning screen. `Esc` on the warning screen quits.

The HUD shows Raw and After flash scores (0-10, hazard line at 7) and the
suppression strength.

## Addon Use

Copy the developer-alpha package into a Godot project and open it once in the
editor so the `.gdextension` is indexed. Render the game into a `SubViewport`
and add a `QuellFilter` that points at it:

```gdscript
var filter := QuellFilter.new()
filter.source_viewport = $Game   # the SubViewport the game renders into
add_child(filter)                # shows it full screen, suppressed
```

`enabled` turns Quell on and off. `source_viewport` and `enabled` are the
whole interface. While enabled, the game is capped at 60 fps with vsync (the
detector counts per 60 Hz frame). The developer-alpha HUD (Quell name, site
link and graph) is always drawn over the output and cannot be turned off.

Requirements: Windows x86_64, Godot 4.7 or newer, the Vulkan renderer (Forward+
or Mobile). The node does nothing in the editor.

## Important

These statements apply to all Quell software.

- Quell software is not a medical device. It is not intended to diagnose,
  prevent, treat or mitigate photosensitive epilepsy or any other condition,
  and has not been evaluated or approved by any regulatory authority.
- Because of bugs or malfunctions, Quell software may fail to reduce flashing,
  may make flashing worse, or may itself cause flashing, flicker or sudden
  changes in the picture, including where the original content has none (for
  example when it starts, stops, or recovers from an error).
- Depending on the PC and its setup (GPU, drivers, display, other software),
  Quell software may not work correctly or at all, and may cause the problems
  described above.
- Quell software has not been certified by, and does not comply with, any
  standard or test.
- Quell software uses its own detection criteria, which differ from other
  tools such as IRIS or the Harding FPA test. Content shown through Quell
  software may fail those tools. (IRIS and Harding FPA are trademarks of their
  respective owners, who are not affiliated with and do not endorse Quell
  software.)
- If you have a history of seizures or epilepsy, or are concerned, do not rely
  on Quell software: consult a doctor and avoid flashing content. If you feel
  dizziness, altered vision, eye or muscle twitching, disorientation or any
  discomfort, stop at once and seek medical advice.
- Minors should use Quell software only with the consent and supervision of a
  parent or guardian.
- Quell software is provided "as is", without warranty of any kind, express or
  implied, including fitness for a particular purpose. To the maximum extent
  permitted by applicable law, the author is not liable for any damage or loss
  arising from its use.
- Raw and After scores are internal Quell signals, not clinical risk
  estimates.

## For Maintainers

With the private `quell-core` checked out next to this repository, install the
locally built addon instead of a release:

```powershell
.\tools\sync_private_core.ps1 ..\quell-core
```

That copies the native addon into `addons/quell_core_native` (ignored by Git).

## License

Quell Godot Developer Alpha uses the Quell Developer Alpha Evaluation License
0.1. See `LICENSE`.

The current alpha package is for Windows x86_64 developer evaluation only. It
does not grant production-use rights.
