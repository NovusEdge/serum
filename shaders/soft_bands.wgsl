// @shader name("Soft Bands") tags(animated)
// @about("Wide diagonal bands of two colours drifting under fine grain.")
// @serum tier(useful) category(background) period(8)
struct Params {
  // @color default(#16213e) label("Base")
  base: vec3f,
  // @color default(#e8a87c) label("Band")
  band: vec3f,
  // @range(1, 12) default(4)
  bands: f32,
  // @range(0.05, 1) default(0.6)
  softness: f32,
  // Whole cycles per 8 s period, so every speed loops without a seam.
  // @range(0, 4) default(1) label("Speed")
  speed: u32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let drift = fract(frame.time / 8.0 * f32(params.speed));
  let along = (p.x * 0.7 + p.y * 0.5) * params.bands;
  let bend = 0.15 * sin(p.x * 3.0 + TAU * drift);
  let wave = 0.5 + 0.5 * cos(TAU * (along + bend + drift));
  let t = smoothstep(0.5 - 0.5 * params.softness, 0.5 + 0.5 * params.softness, wave);
  let c = mix_oklab(params.base, params.band, t) + grain(px, 0.02);
  return vec4f(c, 1.0);
}
