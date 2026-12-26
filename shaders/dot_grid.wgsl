// @shader name("Dot Grid")
// @about("A paper-like grid of dots, each nudged slightly off its place.")
// @serum tier(useful) category(pattern)
struct Params {
  // @range(0.05, 0.45) default(0.15) label("Dot size")
  radius: f32,
  // @range(8, 80) default(24) unit("px") label("Spacing")
  spacing: f32,
  // @color default(#3b4252) label("Ink")
  ink: vec3f,
  // @color default(#eceff4) label("Paper")
  paper: vec3f,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  // Centred, so the margin of clipped dots is the same on every side.
  let cell = (px - 0.5 * frame.resolution) / (params.spacing * frame.dpr);
  let jitter = (hash22(floor(cell)) - 0.5) * 0.1;
  let d = length(fract(cell) - 0.5 - jitter);
  let edge = 0.6 / (params.spacing * frame.dpr);
  let dot_mask = 1.0 - smoothstep(params.radius - edge, params.radius + edge, d);
  return vec4f(mix(params.paper, params.ink, dot_mask), 1.0);
}
