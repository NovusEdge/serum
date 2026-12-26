// @shader name("Hex Pulse") tags(animated)
// @about("A honeycomb of thin outlines with a slow diagonal pulse of light passing through.")
// @serum tier(useful) category(pattern) period(8)
struct Params {
  // @color default(#0c121d) label("Background")
  base: vec3f,
  // @color default(#1d2b40) label("Idle line")
  line: vec3f,
  // @color default(#4fb8ad) label("Pulse")
  glow: vec3f,
  // @range(14, 96) default(30) unit("px") label("Cell size")
  size: f32,
  // @range(0.5, 4) default(1.2) unit("px") label("Line width")
  width: f32,
  // @range(3, 30) default(11) label("Pulse spacing")
  spacing: f32,
  // @range(1, 16) default(5) label("Pulse tightness")
  tightness: f32,
  // @range(0, 0.6) default(0.14) label("Cell fill")
  fill: f32,
  // Whole pulses per 8 s period, so every speed loops without a seam.
  // @int @range(0, 3) default(1) label("Speed")
  speed: u32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let side = params.size * frame.dpr;
  let p = (px - 0.5 * frame.resolution) / side;
  let r = vec2f(1.0, 1.7320508);
  let a = p - r * floor(p / r) - 0.5 * r;
  let q = p - 0.5 * r;
  let b = q - r * floor(q / r) - 0.5 * r;
  var local = a;
  if (dot(b, b) < dot(a, a)) { local = b; }
  let center = p - local;
  let m = abs(local);
  let edge = (0.5 - max(m.x, dot(m, vec2f(0.5, 0.8660254)))) * side;

  let along = dot(center, vec2f(0.8660254, 0.5)) / params.spacing;
  let t = fract(frame.time / 8.0 * f32(params.speed));
  let wave = 0.5 + 0.5 * cos(TAU * (along - t));
  let jitter = 0.8 + 0.4 * hash12(floor(center * 4.0 + 0.5));
  let lit = pow(wave, params.tightness) * jitter;

  let half_width = 0.5 * params.width * frame.dpr;
  let outline = clamp(half_width - edge + 0.5, 0.0, 1.0);
  let halo = exp(-max(edge - half_width, 0.0) / (0.09 * side));

  var c = mix(params.base, params.glow, params.fill * lit);
  c += params.glow * 0.18 * halo * lit;
  c = mix(c, mix_oklab(params.line, params.glow, clamp(lit, 0.0, 1.0)), outline);
  return vec4f(c + grain(px, 0.012), 1.0);
}
