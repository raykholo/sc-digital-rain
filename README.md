# Digital Rain

A SolidCraft plugin: a black and bright green theme, and an optional animated background of
falling glyph columns with fading trails behind the model.

It is a plugin only (`shaders@0.2` and `themes@0.1`): no SolidCraft changes, no WebAssembly, no
code runs on the CPU. The glyphs are drawn by the shader as 5x7 dot patterns made from hashes of
(column, cell, slow time step), so there is no font file. Every column has its own hashed speed,
phase and trail length; the head glyph is brightest and the trail fades behind it. The colour
is the theme's accent, so the rain also suits other themes. Tested on SolidCraft 0.53.0.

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
| Speed | 0.2 to 3 | 1 | How fast the columns fall. |
| Density | 0.1 to 1 | 0.65 | Share of columns that rain. |
| Brightness | 0.1 to 1.5 | 1 | How strong the glyphs and trails are. |

Defaults are calm: a few rows per second, and each glyph changes about every two seconds.

## Frame rate

The background is animated, so SolidCraft redraws it about 30 times a second while its window is
in front, and **lowers that to about 10 a second while the window is behind other windows**. The
shader has no loops and does a fixed, small amount of work per pixel, well inside SolidCraft's
per-pixel budget.

## Files

- `plugin.json`: the manifest.
- `rain.wgsl`: the shader (`fn background`), stateless.
- `digital-rain.json`: the theme, a `solidcraft-theme/1` file.
- `tools/shader-check`: a small naga check that mirrors the rules in SolidCraft's
  `docs/plugin-shaders.md` (at most 64 KiB, validates, no entry points, bindings or other
  declarations of its own): `cargo run --manifest-path tools/shader-check/Cargo.toml -- rain.wgsl`.
- `screenshots/`: the same part with the rain on and off (theme only), from SolidCraft 0.53.0.
- `build.sh`: makes `dist/digital-rain.zip`.

## Licence

MIT OR Apache-2.0, at your option. See `LICENSE` and `LICENSE-APACHE`.
