// @shader name("Ascii Field") tags(animated)
// @about("A drifting noise field typed out in ASCII; the pointer stirs the characters around it.")
// @serum tier(useful) category(pattern) period(8) interactive
struct Params {
  // @color default(#07110d) label("Screen")
  screen: vec3f,
  // @color default(#1f6a49) label("Faint text")
  faint: vec3f,
  // @color default(#7cc596) label("Bright text")
  bright: vec3f,
  // @range(8, 40) default(16) label("Cell size")
  cell: f32,
  // @range(1, 6) default(2.6) label("Field scale")
  scale: f32,
  // @range(0.6, 2) default(1) label("Contrast")
  contrast: f32,
  // @range(0, 3) default(1.6) label("Stir")
  stir: f32,
  // Whole laps of the drift per 8 s period.
  // @range(0, 3) default(1) label("Speed")
  speed: u32,
}

// 5x5 bitmaps, bit row * 5 + column, from the top left: . : - = + * # % @
fn glyph(k: i32) -> u32 {
  if (k == 1) { return 0x20000u; }
  if (k == 2) { return 0x20080u; }
  if (k == 3) { return 0x7c00u; }
  if (k == 4) { return 0xf83e0u; }
  if (k == 5) { return 0x427c84u; }
  if (k == 6) { return 0x1577dd5u; }
  if (k == 7) { return 0xafabeau; }
  if (k == 8) { return 0x19d1173u; }
  if (k == 9) { return 0x1e6d7aeu; }
  return 0u;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let res = frame.resolution;
  let short_side = min(res.x, res.y);
  // Whole device pixels per font dot keep the glyphs crisp; `cell` is the row height at 720p.
  let dot_px = max(floor(params.cell / 8.0 * short_side / 720.0 + 0.5), 1.0);
  let size = vec2f(6.0, 7.0) * dot_px;
  // Cells are centred on the canvas so both edges crop alike.
  let origin = floor(0.5 * res - 0.5 * size);
  let id = floor((floor(px) - origin) / size);
  let local = floor((floor(px) - origin - id * size) / dot_px);

  let centre = origin + (id + 0.5) * size;
  let p = aspect_uv(centre);
  let away = p - aspect_uv(frame.pointer * res);
  let near = exp(-dot(away, away) / 0.05);
  let turned = p - away + rot2(away, params.stir * 2.2 * near);

  let phase = fract(frame.time / 8.0) * f32(params.speed);
  let lap = vec2f(cos(TAU * phase), sin(TAU * phase));
  let q = turned * params.scale;
  let warp = vec2f(gnoise(q * 0.8 + 0.6 * lap + 7.0), gnoise(q * 0.8 - 0.6 * lap.yx + 23.0));
  var v = 0.5 + fbm(q + warp * 1.4 + 0.35 * lap, 3) * 0.95;
  v = clamp((v - 0.5) * params.contrast + 0.5 + 0.22 * near * min(params.stir, 1.0), 0.0, 1.0);
  // The curve keeps the dense glyphs rare, so text laid over the field stays readable.
  let k = i32(min(floor(pow(v, 1.4) * 10.0), 9.0));

  var ink = 0.0;
  if (local.x < 5.0 && local.y >= 1.0 && local.y < 6.0) {
    let bit = u32(local.x) + 5u * u32(local.y - 1.0);
    ink = f32((glyph(k) >> bit) & 1u);
  }

  let tone = mix_oklab(params.faint, params.bright, smoothstep(0.35, 0.95, v));
  let glow = params.screen + params.faint * (0.07 * v * v + 0.05 * near);
  let c = mix(glow, tone, ink);
  let d = aspect_uv(px);
  return vec4f(c * (1.0 - 0.22 * dot(d, d)), 1.0);
}
