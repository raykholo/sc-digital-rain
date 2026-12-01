// Digital Rain: columns of invented-script glyphs falling down the view. Each column has a bright
// head with a soft glow and a long trail that fades. Stateless: every value comes from hashes of
// (column, cell, time step). All original and procedural: no font and no pictures.
// Settings: x = speed, y = density, z = brightness, w = colour (hue in degrees; 0 = the theme's accent).

const CELL_W: f32 = 16.0;       // points, at density 1 or less
const CELL_H: f32 = 24.0;       // points, at density 1 or less
const GLYPH_ASPECT: f32 = 0.64; // glyph width / glyph height: a 7 x 11 grid
const GLYPH_MIN_HZ: f32 = 0.1;  // slowest a glyph is redrawn
const GLYPH_MAX_HZ: f32 = 1.5;  // fastest: independent of fall speed, so a fast fall never strobes
const STROKES: u32 = 4u;
const STROKE_W: f32 = 0.12;      // stroke width, in glyph heights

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

// A point on the glyph's lattice: 3 columns by 5 rows, in glyph heights.
fn rain_lattice(h: u32) -> vec2<f32> {
    return vec2<f32>(0.05 + 0.27 * f32(h % 3u), 0.05 + 0.225 * f32((h >> 4u) % 5u));
}

// Distance from p to the segment a-b.
fn rain_segment(p: vec2<f32>, a: vec2<f32>, b: vec2<f32>) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let t = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
    return length(pa - ba * t);
}

// Coverage 0..1 of the glyph at local position l (0..1 across the cell). The glyph is a few strokes
// (segments, arcs and dots) between hashed lattice points, optionally mirrored.
fn rain_glyph(seed: u32, l: vec2<f32>, px_h: f32) -> f32 {
    let gbox = vec2<f32>(0.76, 0.84);
    var q = (l - (vec2<f32>(1.0) - gbox) * 0.5) / gbox;
    if q.x < 0.0 || q.y < 0.0 || q.x >= 1.0 || q.y >= 1.0 {
        return 0.0;
    }
    q = vec2<f32>(q.x * GLYPH_ASPECT, q.y);
    let flags = rain_hash(seed ^ 0x51ed270bu);
    if (flags & 1u) == 1u {
        q.x = GLYPH_ASPECT - q.x;
    }
    if (flags & 2u) == 2u {
        q.y = 1.0 - q.y;
    }
    let aa = 1.5 / max(px_h, 1.0);
    var cover = 0.0;
    for (var k = 0u; k < STROKES; k++) {
        let h = rain_mix(seed, k + 11u);
        if k >= 2u && (h & 0x10000000u) == 0u {
            continue; // the later strokes are optional, so glyphs differ in weight
        }
        let a = rain_lattice(h);
        let kind = (h >> 8u) & 3u;
        var d = 1.0;
        if kind == 2u {
            // An arc: a ring about a lattice point, kept to one half-plane.
            let c = rain_lattice(h >> 12u);
            let r = 0.12 + 0.22 * rain_unit(h >> 3u);
            let v = q - c;
            let side = (h >> 20u) & 3u;
            let axis = select(v.y, v.x, (side & 1u) == 0u);
            let keep = select((axis < 0.02), (axis > -0.02), (side & 2u) == 0u);
            if keep {
                d = abs(length(v) - r);
            }
        } else if kind == 3u {
            d = length(q - a); // a dot
        } else {
            d = rain_segment(q, a, rain_lattice(h >> 12u));
        }
        cover = max(cover, 1.0 - smoothstep(STROKE_W * 0.5 - aa, STROKE_W * 0.5 + aa, d));
    }
    return cover;
}

// Fully saturated colour of a hue in degrees, as linear light.
fn rain_hue(deg: f32) -> vec3<f32> {
    let p = abs(fract(vec3<f32>(deg / 360.0) + vec3<f32>(1.0, 0.6666667, 0.3333333)) * 6.0 - 3.0);
    return pow(clamp(p - vec3<f32>(1.0), vec3<f32>(0.0), vec3<f32>(1.0)), vec3<f32>(2.2));
}

fn background(px: ScPixel) -> vec4<f32> {
    let speed = clamp(sc.settings.x, 0.0, 10.0);
    let density = clamp(sc.settings.y, 0.0, 3.0);
    let brightness = max(sc.settings.z, 0.0);
    let hue = clamp(sc.settings.w, 0.0, 360.0);

    // Up to density 1 it is the share of columns that rain. Above 1 every column rains and the
    // columns get narrower (and the cells a little shorter), so there are more of them.
    let crowd = max(density, 1.0);
    let cw = CELL_W * sc.scale / crowd;
    let ch = CELL_H * sc.scale / sqrt(crowd);
    let col = u32(floor(px.position.x / cw));
    let row_f = floor(px.position.y / ch);
    let row = u32(max(row_f, 0.0));
    let local = vec2<f32>(fract(px.position.x / cw), fract(px.position.y / ch));

    // Per column: is it raining, how fast, where in its cycle, how long a trail.
    let hc = rain_hash(col * 1597u + 17u);
    if density < 1.0 && rain_unit(hc) > density {
        return vec4<f32>(0.0);
    }
    let h2 = rain_mix(hc, 2u);
    let h3 = rain_mix(hc, 3u);
    let h4 = rain_mix(hc, 4u);
    let rows_in_view = sc.size.y / ch;
    let trail = mix(10.0, 34.0, rain_unit(h3));
    let gap = mix(2.0, 14.0, rain_unit(h4));
    let period = rows_in_view + trail + gap;
    let rows_per_s = mix(2.5, 6.0, rain_unit(h2)) * speed * sqrt(crowd);
    let head = fract(sc.time * rows_per_s / period + rain_unit(rain_mix(hc, 5u))) * period;

    // Rows behind the head: 0 at the head's own cell.
    let behind = head - (row_f + 0.5);
    if behind < -0.5 || behind > trail {
        return vec4<f32>(0.0);
    }
    let fade = pow(clamp(1.0 - max(behind, 0.0) / trail, 0.0, 1.0), 1.4);
    let is_head = select(0.0, 1.0, behind < 0.5);

    // Each cell redraws its glyph at its own slow rate, fading from one glyph to the next.
    let cell_seed = rain_mix(rain_mix(hc, row), 6u);
    let hz = mix(GLYPH_MIN_HZ, GLYPH_MAX_HZ, rain_unit(rain_mix(cell_seed, 7u)));
    let t = sc.time * hz + rain_unit(cell_seed) * 8.0;
    let tick = u32(floor(t));
    let blend = smoothstep(0.7, 1.0, fract(t));
    let px_h = ch * 0.84;
    var glyph = rain_glyph(rain_mix(cell_seed, tick), local, px_h);
    if blend > 0.0 {
        glyph = mix(glyph, rain_glyph(rain_mix(cell_seed, tick + 1u), local, px_h), blend);
    }

    // The head has a soft glow around its glyph, filling its cell.
    let c = local - vec2<f32>(0.5);
    let glow = is_head * 0.32 * exp(-dot(c, c) * 9.0);
    let level = max(glyph * mix(fade, 1.0, is_head), glow) * brightness;

    var base = sc.accent.rgb;
    if hue >= 0.5 {
        base = rain_hue(hue);
    }
    // The head is nearly white on a dark view; other cells are the base colour.
    let tint = mix(base, mix(base, vec3<f32>(1.0), 0.7), is_head * sc.dark);
    return vec4<f32>(tint, clamp(level, 0.0, 1.0));
}
