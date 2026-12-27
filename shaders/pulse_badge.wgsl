// @shader name("Pulse Badge") tags(animated)
// @about("A live indicator: a solid dot sending out fading rings beside its label.")
// @serum tier(useful) category(ui) period(2)
struct Params {
  // @color default(#121419) label("Background")
  background: vec3f,
  // @color default(#ff4d5e) label("Dot")
  dot_color: vec3f,
  // @color default(#d9dde5) label("Label")
  ink: vec3f,
  // @range(0.03, 0.11) default(0.06) label("Dot size")
  size: f32,
  // @range(1, 4) default(2) int label("Rings")
  rings: u32,
  // @range(0.05, 0.3) default(0.14) label("Ring reach")
  reach: f32,
  // @bool default(true) label("Show LIVE")
  show_label: u32,
  // Whole beats per 2 s period, so every value loops without a seam.
  // @range(1, 3) default(1) label("Speed")
  speed: u32,
}

fn stroke(p: vec2f, a: vec2f, b: vec2f) -> f32 {
  let ab = b - a;
  let h = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
  return length(p - a - ab * h);
}

// "LIVE" in units of the cap height, 2.95 wide.
fn word(p: vec2f) -> f32 {
  var d = stroke(p, vec2f(0.0, 0.0), vec2f(0.0, 1.0));
  d = min(d, stroke(p, vec2f(0.0, 0.0), vec2f(0.6, 0.0)));
  d = min(d, stroke(p, vec2f(0.95, 0.0), vec2f(0.95, 1.0)));
  d = min(d, stroke(p, vec2f(1.3, 1.0), vec2f(1.65, 0.0)));
  d = min(d, stroke(p, vec2f(1.65, 0.0), vec2f(2.0, 1.0)));
  d = min(d, stroke(p, vec2f(2.35, 0.0), vec2f(2.35, 1.0)));
  d = min(d, stroke(p, vec2f(2.35, 1.0), vec2f(2.95, 1.0)));
  d = min(d, stroke(p, vec2f(2.35, 0.5), vec2f(2.85, 0.5)));
  return min(d, stroke(p, vec2f(2.35, 0.0), vec2f(2.95, 0.0)));
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let edge = 1.0 / min(frame.resolution.x, frame.resolution.y);
  let size = params.size;
  let cap = 0.105;
  let gap = 0.11;
  var centre = vec2f(0.0);
  if (params.show_label != 0u) {
    centre.x = -0.5 * (2.0 * size + gap + 2.95 * cap) + size;
  }
  let r = length(p - centre);
  let beat = frame.time / 2.0 * f32(params.speed);

  var col = params.background;
  for (var i = 0u; i < params.rings; i++) {
    let age = fract(beat + (f32(i) + 0.45) / f32(params.rings));
    let radius = size + params.reach * (1.0 - (1.0 - age) * (1.0 - age));
    let alpha = (1.0 - age) * (1.0 - age) * smoothstep(0.0, 0.12, age);
    let band = 1.0 - smoothstep(0.003, 0.003 + 2.0 * edge, abs(r - radius));
    let wash = 0.22 * (1.0 - smoothstep(radius - edge, radius + edge, r));
    col = mix(col, params.dot_color, alpha * max(band, wash));
  }

  let throb = size * (1.0 + 0.06 * sin(TAU * fract(beat * f32(params.rings))));
  col += params.dot_color * 0.25 * exp(-max(r - throb, 0.0) / 0.025);
  col = mix(col, params.dot_color, 1.0 - smoothstep(throb - edge, throb + edge, r));

  if (params.show_label != 0u) {
    let origin = vec2f(centre.x + size + gap, -0.5 * cap);
    let half_width = 0.11 * cap;
    let d = word((p - origin) / cap) * cap;
    col = mix(col, params.ink, 1.0 - smoothstep(half_width - edge, half_width + edge, d));
  }
  col += (ign(px) - 0.5) / 255.0;
  return vec4f(clamp(col, vec3f(0.0), vec3f(1.0)), 1.0);
}
