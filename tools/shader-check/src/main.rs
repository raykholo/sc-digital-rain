//! Checks a plugin background shader the way docs/plugin-shaders.md says the host does:
//! at most 64 KiB, parses and validates after the host's declarations, has `fn background`,
//! and declares no entry point, binding, uniform/storage/workgroup variable, override or `enable`.
//! Usage: shader-check <shader.wgsl>
use naga::valid::{Capabilities, ValidationFlags, Validator};

const PRELUDE: &str = r"
struct ScHost {
    size: vec2<f32>, time: f32, scale: f32,
    right: vec4<f32>, up: vec4<f32>, forward: vec4<f32>,
    top: vec4<f32>, bottom: vec4<f32>, accent: vec4<f32>, text: vec4<f32>,
    dark: f32, frame: f32, state_size: vec2<f32>, settings: vec4<f32>,
}
struct ScPixel { uv: vec2<f32>, position: vec2<f32>, ray: vec3<f32>, }
@group(0) @binding(0) var<uniform> sc: ScHost;
@group(0) @binding(1) var sc_clamp: sampler;
@group(0) @binding(2) var sc_repeat: sampler;
struct ScVarying {
    @builtin(position) clip: vec4<f32>,
    @location(0) uv: vec2<f32>,
    @location(1) ray: vec3<f32>,
}
@vertex
fn sc_vertex(@builtin(vertex_index) index: u32) -> ScVarying {
    let ndc = vec2<f32>(f32((index << 1u) & 2u) * 2.0 - 1.0, f32(index & 2u) * 2.0 - 1.0);
    var out: ScVarying;
    out.clip = vec4<f32>(ndc, 0.0, 1.0);
    out.uv = vec2<f32>(ndc.x * 0.5 + 0.5, 0.5 - ndc.y * 0.5);
    out.ray = sc.forward.xyz + ndc.x * sc.right.xyz + ndc.y * sc.up.xyz;
    return out;
}
@fragment
fn sc_fragment(v: ScVarying) -> @location(0) vec4<f32> {
    return clamp(background(ScPixel(v.uv, v.uv * sc.size, normalize(v.ray))), vec4<f32>(0.0), vec4<f32>(1.0));
}
";

fn main() {
    let path = std::env::args().nth(1).expect("usage: shader-check <shader.wgsl>");
    let src = std::fs::read_to_string(&path).expect("shader must be UTF-8");
    let mut bad = Vec::new();
    if src.len() > 64 * 1024 {
        bad.push(format!("{} bytes, over 64 KiB", src.len()));
    }
    // The shader beside the host's structs only (a private stand-in for `sc`), so anything it
    // declares itself shows up alone.
    match naga::front::wgsl::parse_str(&src_with_decls(&src)) {
        Ok(m) => {
            let own: Vec<_> = m.entry_points.iter().map(|e| e.name.clone()).collect();
            if !own.is_empty() {
                bad.push(format!("entry points of its own: {own:?}"));
            }
            for (_, g) in m.global_variables.iter() {
                if g.name.as_deref() != Some("sc") && (g.binding.is_some() || !matches!(g.space, naga::AddressSpace::Private)) {
                    bad.push(format!("global {:?} is a binding or not private ({:?})", g.name, g.space));
                }
            }
            if m.overrides.iter().count() > 0 {
                bad.push("declares an override".into());
            }
            if !m.functions.iter().any(|(_, f)| f.name.as_deref() == Some("background")) {
                bad.push("no fn background".into());
            }
            if m.functions.iter().any(|(_, f)| f.name.as_deref().is_some_and(|n| n.starts_with("sc_"))) {
                bad.push("a function named sc_*".into());
            }
        }
        Err(e) => bad.push(format!("parse (shader + declarations): {}", e.emit_to_string(&src_with_decls(&src)))),
    }
    if src.lines().any(|l| l.trim_start().starts_with("enable ")) {
        bad.push("uses enable".into());
    }
    // The full module the host builds: shader first, then its prelude with entry points.
    let full = format!("{src}\n{PRELUDE}");
    match naga::front::wgsl::parse_str(&full) {
        Ok(m) => {
            if let Err(e) = Validator::new(ValidationFlags::all(), Capabilities::empty()).validate(&m) {
                bad.push(format!("validate: {e:?}"));
            }
        }
        Err(e) => bad.push(format!("parse (full module): {}", e.emit_to_string(&full))),
    }
    if bad.is_empty() {
        println!("OK {path}: {} bytes, validates with naga", src.len());
    } else {
        for b in &bad {
            eprintln!("FAIL {path}: {b}");
        }
        std::process::exit(1);
    }
}

fn src_with_decls(src: &str) -> String {
    let decls = PRELUDE.split("@group(0) @binding(0)").next().unwrap();
    format!("{src}\n{decls}\nvar<private> sc: ScHost;\n")
}
