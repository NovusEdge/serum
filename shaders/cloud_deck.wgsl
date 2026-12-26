// @shader name("Cloud Deck") tags(animated)
// @about("Flat layers of soft cloud drifting across a pale sky.")
// @serum tier(useful) category(background) period(16)
struct Params {
  // @color default(#8fb6da) label("Upper sky")
  zenith: vec3f,
  // @color default(#e9e6e1) label("Horizon")
  horizon: vec3f,
  // @color default(#fbfaf7) label("Cloud")
  cloud: vec3f,
  // @color default(#b3c2d8) label("Cloud shade")
  shade_tint: vec3f,
  // @range(2, 6) default(4) int label("Layers")
  layers: u32,
  // @range(0, 1) default(0.55) label("Coverage")
  coverage: f32,
  // @range(0.2, 1) default(0.5) label("Softness")
  softness: f32,
  // @range(0, 1) default(0.6) label("Puffiness")
  puffiness: f32,
}

// Value noise along x that repeats every `wrap` cells, so scrolling by `wrap` loops.
fn ring_noise(x: f32, wrap: f32, seed: f32) -> f32 {
  let i = floor(x);
  let f = x - i;
  let a = i - wrap * floor(i / wrap);
  let b = i + 1.0 - wrap * floor((i + 1.0) / wrap);
  return mix(hash12(vec2f(a, seed)), hash12(vec2f(b, seed)), f * f * (3.0 - 2.0 * f));
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let t = fract(frame.time / 16.0);
  let e = 1.0 / min(frame.resolution.x, frame.resolution.y);
  var c = mix_oklab(params.zenith, params.horizon, smoothstep(0.0, 0.95, uv.y));
  let n = f32(params.layers);
  // Far layers first: higher, thinner and closer to the sky colour.
  for (var i = 0u; i < params.layers; i++) {
    let near = (f32(i) + 1.0) / n;
    let seed = f32(i) * 13.0 + 5.0;
    let base = mix(0.27, -0.33, f32(i) / (n - 1.0));
    let thick = 0.07 + 0.11 * near;
    let above = p.y - base;
    if (above > thick * 2.0 || above < -thick) {
      continue;
    }
    let freq = mix(3.2, 1.7, near);
    // One wrap per loop. Far layers are denser, so they need more cells before repeating on screen.
    let wrap = select(4.0, 5.0, near < 0.5);
    let x = p.x * freq + t * wrap + seed;
    let body = ring_noise(x, wrap, seed);
    let puff = ring_noise(x * 3.0, wrap * 3.0, seed + 1.0);
    let knot = ring_noise(x * 7.0, wrap * 7.0, seed + 2.0);
    let swell = smoothstep(0.85 - params.coverage, 1.25 - params.coverage, body);
    // Folding the noise turns its ridges into rounded lobes with creases between them.
    let lobes = 0.7 * abs(2.0 * puff - 1.0) + 0.3 * abs(2.0 * knot - 1.0);
    let bumps = params.puffiness * (lobes - 0.4);
    // The square root rounds each bank's ends into shoulders instead of straight ramps.
    let top = thick * sqrt(swell) * (0.85 + 1.2 * bumps);
    let soft = max(thick * 0.35 * params.softness, e);
    let upper = 1.0 - smoothstep(top - soft, top + soft, above);
    let lower = smoothstep(-soft * 2.0, soft, above);
    let alpha = upper * lower * smoothstep(0.0, 0.35, swell) * mix(0.6, 0.95, near);
    let lit = smoothstep(-0.1, 0.9, above / max(top, 0.001));
    var tone = mix(params.shade_tint, params.cloud, lit);
    tone = mix(params.horizon, tone, 0.45 + 0.55 * near);
    c = mix(c, tone, alpha);
  }
  c += (ign(px) - 0.5) / 255.0;
  return vec4f(c, 1.0);
}
