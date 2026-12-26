// @shader name("Arc Spinner") tags(animated)
// @about("The classic indeterminate spinner: one arc stretching and shrinking as it turns.")
// @serum tier(useful) category(ui) period(2)
struct Params {
  // @color default(#14161c) label("Background")
  background: vec3f,
  // @color default(#7cc4ff) label("Arc")
  arc: vec3f,
  // @range(0.1, 0.4) default(0.22) label("Radius")
  radius: f32,
  // @range(0.01, 0.07) default(0.032) label("Thickness")
  thickness: f32,
  // @range(0.3, 0.9) default(0.75) label("Longest sweep")
  sweep: f32,
  // @range(0, 1) default(0.85) label("Trail fade")
  fade: f32,
  // @range(0, 0.4) default(0.09) label("Track")
  track: f32,
  // @range(1, 3) default(1) label("Turns")
  turns: u32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let aa = 1.0 / min(frame.resolution.x, frame.resolution.y);
  // Offset so that frame 0, the still, shows a long arc.
  let t = fract(frame.time / 2.0 + 0.45);

  let shortest = 0.05 * TAU;
  let stretch = params.sweep * TAU - shortest;
  let grow = smoothstep(0.0, 0.5, t);
  let shrink = smoothstep(0.5, 1.0, t);
  // The head runs ahead, then the tail catches up. Subtracting stretch * t makes
  // the tail's extra travel cancel over one period.
  let tail = TAU * f32(params.turns) * t + stretch * (shrink - t) - 0.5 * PI;
  let len = shortest + stretch * (grow - shrink);

  // Angles run clockwise on screen.
  let angle = atan2(-p.y, p.x);
  let along = fract((angle - tail) / TAU) * TAU;
  let half = 0.5 * params.thickness;
  let ring = abs(length(p) - params.radius);
  var d = ring;
  var s = clamp(along / len, 0.0, 1.0);
  if (along > len) {
    let head_at = params.radius * vec2f(cos(tail + len), -sin(tail + len));
    let tail_at = params.radius * vec2f(cos(tail), -sin(tail));
    let to_head = length(p - head_at);
    let to_tail = length(p - tail_at);
    d = min(to_head, to_tail);
    s = select(0.0, 1.0, to_head < to_tail);
  }
  let alpha = mix(1.0 - params.fade, 1.0, s);
  let body = (1.0 - smoothstep(half - aa, half + aa, d)) * alpha;
  let rail = (1.0 - smoothstep(half - aa, half + aa, ring)) * params.track;
  let halo = exp(-max(d - half, 0.0) / (params.thickness * 0.9)) * 0.12 * alpha * alpha;

  var c = mix(params.background, params.arc, rail);
  c = mix(c, params.arc, halo);
  c = mix(c, params.arc, body);
  return vec4f(c + grain(px, 0.008), 1.0);
}
