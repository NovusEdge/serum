// @shader name("Bayer Gradient") tags(animated)
// @about("A slow two-colour gradient broken into chunky 8x8 ordered dither.")
// @serum tier(useful) category(background) period(8)
struct Params {
  // @color default(#12112b) label("Dark")
  dark: vec3f,
  // @color default(#6c74e8) label("Light")
  light: vec3f,
  // @range(1, 12) step(1) default(3) unit("px") label("Pixel size")
  pixel: f32,
  // @angle default(2.2) label("Direction")
  direction: f32,
  // @range(0.4, 2.5) default(1.3) label("Spread")
  spread: f32,
  // @range(0, 0.4) default(0.16) label("Swell")
  swell: f32,
  // Whole cycles per 8 s period, so every speed loops without a seam.
  // @range(0, 3) default(1) label("Speed")
  speed: u32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let cell = max(1.0, floor(params.pixel * frame.dpr + 0.5));
  let id = floor(px / cell);
  let p = aspect_uv((id + 0.5) * cell);
  let turn = TAU * fract(frame.time / 8.0 * f32(params.speed));

  let q = rot2(p, -params.direction);
  let bend = sin(q.y * 4.2 + turn) + 0.5 * sin(q.y * 7.9 - q.x * 3.1 - turn + 1.7);
  let v = 0.5 + q.x / params.spread + params.swell * bend;
  let lit = smoothstep(0.0, 1.0, v) > bayer8(id);
  return vec4f(select(params.dark, params.light, lit), 1.0);
}
