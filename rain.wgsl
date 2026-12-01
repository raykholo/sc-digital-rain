// Digital Rain: columns of dot-matrix glyphs falling down the view, each with a bright head and
// a trail that fades. Stateless: every value comes from hashes of (column, cell, time step).
// Settings: x = speed, y = density, z = brightness. Colour comes from the theme's accent.

const CELL_W: f32 = 14.0;   // points
const CELL_H: f32 = 20.0;   // points
const GLYPH_STEP_HZ: f32 = 0.6; // how often a glyph is redrawn; slow, so it never strobes

fn rain_hash(x: u32) -> u32 {
    var h = x * 747796405u + 2891336453u;
    h = ((h >> ((h >> 28u) + 4u)) ^ h) * 277803737u;
    return (h >> 22u) ^ h;
}

fn rain_mix(a: u32, b: u32) -> u32 {
    return rain_hash(a ^ (b * 2654435761u + 0x9e3779b9u));
}

fn rain_unit(h: u32) -> f32 {
    return f32(h & 0xffffffu) / 16777216.0;
}

// One lit/unlit dot of a 5x7 glyph: bit (gy * 5 + gx) of 35 hashed bits.
fn rain_dot(seed: u32, gx: i32, gy: i32) -> bool {
    let bit = u32(gy * 5 + gx);
    let h = select(rain_hash(seed ^ 0x51ed270bu), seed, bit < 32u);
    return ((h >> (bit & 31u)) & 1u) == 1u;
}

// Coverage 0..1 of the glyph at local position l (0..1 across the cell).
fn rain_glyph(seed: u32, l: vec2<f32>) -> f32 {
    let g = (l - vec2<f32>(0.14, 0.1)) / vec2<f32>(0.72, 0.8) * vec2<f32>(5.0, 7.0);
    if g.x < 0.0 || g.y < 0.0 || g.x >= 5.0 || g.y >= 7.0 {
        return 0.0;
    }
    let cell = vec2<i32>(floor(g));
    if !rain_dot(seed, cell.x, cell.y) {
        return 0.0;
    }
    let d = length(fract(g) - vec2<f32>(0.5));
    return 1.0 - smoothstep(0.28, 0.44, d);
}

fn background(px: ScPixel) -> vec4<f32> {
    let speed = max(sc.settings.x, 0.0);
    let density = clamp(sc.settings.y, 0.0, 1.0);
    let brightness = max(sc.settings.z, 0.0);

    let cw = CELL_W * sc.scale;
    let ch = CELL_H * sc.scale;
    let col = u32(floor(px.position.x / cw));
    let row_f = floor(px.position.y / ch);
    let row = u32(max(row_f, 0.0));
    let local = vec2<f32>(fract(px.position.x / cw), fract(px.position.y / ch));

    // Per column: is it raining, how fast, where in its cycle, how long a trail.
    let hc = rain_hash(col * 1597u + 17u);
    if rain_unit(hc) > density {
        return vec4<f32>(0.0);
    }
    let h2 = rain_mix(hc, 2u);
    let h3 = rain_mix(hc, 3u);
    let h4 = rain_mix(hc, 4u);
    let rows_in_view = sc.size.y / ch;
    let trail = mix(7.0, 20.0, rain_unit(h3));
    let gap = mix(2.0, 14.0, rain_unit(h4));
    let period = rows_in_view + trail + gap;
    let rows_per_s = mix(2.5, 6.0, rain_unit(h2)) * speed;
    let head = fract(sc.time * rows_per_s / period + rain_unit(rain_mix(hc, 5u))) * period;

    // Rows behind the head: 0 at the head's own cell.
    let behind = head - (row_f + 0.5);
    if behind < -0.5 || behind > trail {
        return vec4<f32>(0.0);
    }
    let fade = pow(clamp(1.0 - max(behind, 0.0) / trail, 0.0, 1.0), 1.6);
    let is_head = select(0.0, 1.0, behind < 0.5);

    // The glyph in this cell changes slowly, each cell on its own phase.
    let cell_seed = rain_mix(rain_mix(hc, row), 6u);
    let tick = u32(floor(sc.time * GLYPH_STEP_HZ + rain_unit(cell_seed) * 8.0));
    let glyph = rain_glyph(rain_mix(cell_seed, tick), local);

    let level = mix(fade, 1.0, is_head) * glyph * brightness;
    // The head is nearly white on a dark view; other cells are the accent.
    let tint = mix(sc.accent.rgb, mix(sc.accent.rgb, vec3<f32>(1.0), 0.7), is_head * sc.dark);
    return vec4<f32>(tint, clamp(level, 0.0, 1.0));
}
