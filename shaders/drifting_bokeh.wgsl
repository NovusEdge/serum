// @shader name("Drifting Bokeh") tags(animated)
// @about("Soft out-of-focus discs of light drifting and breathing over a dusk gradient.")
// @serum tier(useful) category(background) period(8)
struct Params {
  // @color default(#141a2e) label("Sky")
  sky: vec3f,
  // @color default(#2e2236) label("Dusk")
  dusk: vec3f,
  // @color default(#f2b585) label("Warm light")
  warm: vec3f,
  // @color default(#7f9bd1) label("Cool light")
  cool: vec3f,
  // @range(4, 32) default(18) int label("Lights")
  count: u32,
  // @range(0.04, 0.2) default(0.1) label("Disc size")
  size: f32,
  // @range(0.05, 0.8) default(0.25) label("Defocus")
  defocus: f32,
  // @range(0, 0.8) default(0.42) label("Brightness")
  brightness: f32,
  // @range(0, 1) default(0.5) label("Drift")
  drift: f32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let span = frame.resolution / min(frame.resolution.x, frame.resolution.y);
  let e = 1.0 / min(frame.resolution.x, frame.resolution.y);
  let a = TAU * fract(frame.time / 8.0);
  var c = mix_oklab(params.sky, params.dusk, smoothstep(0.1, 1.0, uv.y));
  for (var i = 0u; i < params.count; i++) {
    let fi = f32(i);
    let h = hash32(vec2f(fi, 3.0));
    let phase = TAU * h.x;
    // A low-discrepancy sequence spreads the discs; pure hashing clumps them.
    let home = (fract(vec2f(0.31, 0.62) + fi * vec2f(0.7548777, 0.5698403)) - 0.5) * span;
    let pos = home + params.drift * 0.07 * vec2f(cos(a + phase), sin(a + phase * 1.7));
    let breath = cos(a + TAU * h.y);
    let r = params.size * (0.45 + 1.1 * h.z) * (1.0 + 0.08 * breath);
    let soft = max(r * params.defocus, e);
    let d = length(p - pos);
    if (d > r + soft) {
      continue;
    }
    let disc = 1.0 - smoothstep(r - soft, r + soft, d);
    // A real aperture leaves the edge of the disc a little brighter than its middle.
    let rim = 0.62 + 0.38 * smoothstep(0.45, 1.0, d / r);
    let light = mix(params.warm, params.cool, step(0.6, h.y));
    // Squaring the hash leaves a few bright discs among many faint ones.
    let level = params.brightness * (0.22 + 0.78 * h.x * h.x) * (0.85 + 0.15 * breath);
    // Screen blend: overlapping discs add up like light instead of averaging to a flat tone.
    c += light * (1.0 - c) * disc * rim * level * 1.35;
  }
  c += grain(px, 0.012);
  return vec4f(c, 1.0);
}
