# Quell Godot

Godot binding and demo project for Quell.

Current developer-alpha package version: `0.4.0-developer-alpha`.

## Links

- Official site: <https://quell.komm64.com>
- Godot Asset Store: <https://store.godotengine.org/asset/komm64/quell/>
- Releases (developer-alpha packages): <https://github.com/komm64/quell-godot/releases>

This repository contains the public Godot demo:

- `QuellFilter` is provided by the native GDExtension (`addons/quell_core_native`).
- `scripts/`, `scenes/` and `shaders/` contain the demo.

The core implementation is intentionally not committed to this repository.

## What changed in 0.4.0

`QuellFilter` replaces `QuellRuntime`. It runs the same detector and the same
After limiter as Quell Desktop, on Godot's RenderingDevice (Vulkan): on the
test cases, its output frames are bit-identical to Quell Desktop's.

- Most frames pass through unchanged. When the picture would flash too much
  (by Quell's own reading of the WCAG 2.2 flash thresholds), it tries to smooth
  the change over time to keep it under its own limit. It does not always
  succeed.
- The first few flashes pass by design: suppression starts when the count
  nears the limit, not earlier.

## Install Private Core Locally

From this repository:

```powershell
.\tools\sync_private_core.ps1 ..\quell-core
```

That copies the native addon into `addons/quell_core_native` (ignored by Git).

## Run Demo

```powershell
godot --path .
```

A synthetic flashing scene runs through `QuellFilter`:

- `1`-`4`: pattern (luminance flash, red flash, stripes, mixed)
- `Space`: Quell on/off. **Off shows the flashing as it is.**
- `Esc`: quit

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

Quell for Godot is an experimental developer evaluation build. **It is not a
medical device and is not certified against any standard. If you have
photosensitive epilepsy, do not rely on it.** It is not a diagnostic,
prevention or treatment tool, a certification service, a standards-conformance
checker, or a guarantee that content is safe for photosensitive viewers. Raw and
After scores are internal Quell signals, not clinical risk estimates.

## License

Quell Godot Developer Alpha uses the Quell Developer Alpha Evaluation License
0.1. See `LICENSE`.

The current alpha package is for Windows x86_64 developer evaluation only. It
does not grant production-use rights.
