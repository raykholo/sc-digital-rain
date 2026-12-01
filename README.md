# Digital Rain

A SolidCraft plugin: a black and bright green theme, and an optional animated background of
falling columns of invented-script glyphs, each with a glowing head and a long fading trail,
behind the model.

It is a plugin only (`shaders@0.2` and `themes@0.1`): no SolidCraft changes, no WebAssembly, no
code runs on the CPU. The glyphs are drawn by the shader on a 7x11 grid as a few strokes (segments,
arcs and dots) between hashed points, sometimes mirrored, so each looks like a character of an
invented script; there is no font file and no copied characters. Every column has its own hashed
speed, phase and trail length; the head glyph is brightest, with a soft glow, and the trail fades
behind it. Each glyph changes at its own slow rate. By default the colour is the theme's accent, so
the rain also suits other themes; the Colour slider picks any hue. Tested on SolidCraft 0.53.0.

## Install

1. Download `digital-rain.zip` (or run `./build.sh` to make it from this folder).
2. In SolidCraft: Preferences > Plugins > **Install plugin...**, choose the `.zip`, review, install.
   Or with a script: `plugin.install {"path": "digital-rain.zip"}`.
3. Theme: Preferences > Appearance > Theme > **Digital Rain**.
4. Rain: the plugin's card in Preferences > Plugins > switch on the **Digital Rain** background.
   Scripted: `ui.prefs {"theme": "plugin:digital-rain/digital-rain", "background_shader": "digital-rain/rain"}`.

The theme works without the rain, and the rain works on any theme. Switch the background off for
the theme alone (`ui.prefs {"background_shader": ""}`).

## Sliders

On the plugin's card, under the background's switch:

| Slider | Range | Default | Does |
|---|---|---|---|
| Speed | 0.2 to 10 | 1 | How fast the columns fall. |
| Density | 0.1 to 3 | 0.65 | Up to 1: the share of columns that rain. Above 1: every column rains and the columns are narrower, so up to about 3 times as many. |
| Brightness | 0.1 to 1.5 | 1 | How strong the glyphs and trails are. |
| Colour | 0 to 360 | 0 | 0 follows the theme's accent. 1 to 360 is that hue (in degrees) at full saturation; the head glyph stays brighter. |

Defaults are calm: a few rows per second, and each glyph changes about every one to ten seconds.

## Motion

The rain is gentle by design and made not to flash. Glyphs fade from one to the next and change
at most about 1.5 times a second each, at their own phases, however fast the columns fall: Speed
changes how fast the columns move, not how often glyphs change. No part of the picture blinks as a
whole. If any motion bothers you, lower Speed and Brightness or switch the background off; the
theme works without it.

## Frame rate

The background is animated, so SolidCraft redraws it about 30 times a second while its window is
in front, and **lowers that to about 10 a second while the window is behind other windows**. The
shader does a fixed, small amount of work per pixel (a loop of four strokes, drawn for at most two
glyphs: roughly a tenth of SolidCraft's per-pixel budget of 1024 loop iterations and calls), at
every Speed, Density and Colour.

## Files

- `plugin.json`: the manifest.
- `rain.wgsl`: the shader (`fn background`), stateless.
- `digital-rain.json`: the theme, a `solidcraft-theme/1` file.
- `tools/shader-check`: a small naga check that mirrors the rules in SolidCraft's
  `docs/plugin-shaders.md` (at most 64 KiB, validates, no entry points, bindings or other
  declarations of its own): `cargo run --manifest-path tools/shader-check/Cargo.toml -- rain.wgsl`.
- `screenshots/`: the same part with the rain on, with Speed 6, Density 2.5 and a custom Colour, and
  off (theme only), from SolidCraft 0.53.0.
- `build.sh`: makes `dist/digital-rain.zip`.

## Licence

MIT OR Apache-2.0, at your option. See `LICENSE` and `LICENSE-APACHE`.
