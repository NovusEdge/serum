// @shader name("Reeded Glass") tags(animated)
// @about("Coloured light drifting behind vertical flutes of ribbed glass.")
// @serum tier(useful) category(texture) period(10)
struct Params {
  // @color default(#101828) label("Backdrop")
  backdrop: vec3f,
  // @color default(#ff7a45) label("Warm light")
  warm: vec3f,
  // @color default(#2fb8ac) label("Cool light")
  cool: vec3f,
  // @color default(#f4d9ff) label("Pale light")
  pale: vec3f,
  // @range(0.025, 0.2) default(0.072) label("Flute width")
  width: f32,
  // @range(0, 2) default(0.9) label("Refraction")
  refraction: f32,
  // @range(0, 1) default(0.55) label("Edge highlight")
  highlight: f32,
  // Whole cycles per 10 s period, so every speed loops.
  // @range(0, 3) default(1) label("Speed")
  speed: u32,
}

fn glow(p: vec2f, at: vec2f, radius: f32) -> f32 {
  let d = (p - at) / radius;
  return exp(-dot(d, d));
}

fn field(p: vec2f) -> vec3f {
  let a = TAU * fract(frame.time / 10.0 * f32(params.speed));
  let turn = vec2f(cos(a), sin(a));
  var c = params.backdrop;
  c = mix(c, params.cool, glow(p, vec2f(-0.38, -0.08) + 0.22 * turn, 0.42));
  c = mix(c, params.warm, glow(p, vec2f(0.3, 0.1) - 0.25 * turn.yx, 0.34));
  c = mix(c, params.pale, glow(p, vec2f(0.05, -0.2) + vec2f(0.45 * turn.y, 0.12 * turn.x), 0.17));
  return c;
}

// The glass at horizontal position x: each flute is a cylindrical lens over the field.
fn through(x: f32, y: f32) -> vec3f {
  let u = 2.0 * fract(x / params.width) - 1.0;
  // Slope of a cylinder's surface, kept finite at the grooves.
  let bend = u / sqrt(1.0 - 0.75 * u * u);
  var c = field(vec2f(x + params.refraction * params.width * bend, y));
  let groove = smoothstep(0.62, 1.0, abs(u));
  c *= 1.0 - 0.45 * params.highlight * groove;
  let shine = exp(-(u + 0.55) * (u + 0.55) * 40.0) + 0.35 * exp(-(u - 0.8) * (u - 0.8) * 120.0);
  return c + params.highlight * shine * (0.07 + 0.3 * c);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let third = 1.0 / (3.0 * min(frame.resolution.x, frame.resolution.y));
  // Three taps across the pixel anti-alias the jump at each groove.
  var c = (through(p.x - third, p.y) + through(p.x, p.y) + through(p.x + third, p.y)) / 3.0;
  c += grain(px, 0.012);
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
