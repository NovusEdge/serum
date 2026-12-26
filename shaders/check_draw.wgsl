// @shader name("Check Draw") tags(animated)
// @about("A success mark: a ring draws on, fills, and a tick strokes in, then it resets.")
// @serum tier(useful) category(ui) period(3)
struct Params {
  // @color default(#14171c) label("Background")
  background: vec3f,
  // @color default(#2fa86f) label("Success")
  accent: vec3f,
  // @color default(#f4fbf7) label("Tick")
  tick: vec3f,
  // @range(0.16, 0.38) default(0.28) label("Radius")
  radius: f32,
  // @range(0.015, 0.06) default(0.032) label("Stroke")
  stroke: f32,
  // @range(0, 0.15) default(0.06) label("Pop")
  pop: f32,
  // @range(0, 1) default(0.4) label("Glow")
  glow: f32,
}

fn segment(p: vec2f, a: vec2f, b: vec2f) -> f32 {
  let ab = b - a;
  let h = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
  return length(p - a - ab * h);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  // Offset so the frame at t = 0 shows the finished mark.
  let s = fract(frame.time / 3.0 + 0.74);
  let draw = smoothstep(0.02, 0.28, s);
  let fill = smoothstep(0.26, 0.42, s);
  let mark = smoothstep(0.4, 0.6, s);
  let bump = sin(PI * clamp((s - 0.56) / 0.16, 0.0, 1.0));
  let show = 1.0 - smoothstep(0.88, 0.98, s);

  let p = aspect_uv(px) / (1.0 + params.pop * bump);
  let aa = 1.0 / min(frame.resolution.x, frame.resolution.y);
  let r = params.radius;
  let hw = 0.5 * params.stroke;
  let d = length(p);

  // Ring, drawn clockwise from the top with round caps.
  let turn = fract(atan2(p.x, p.y) / TAU);
  var ring_d = abs(d - r);
  if (turn > draw) {
    let end = TAU * draw;
    ring_d = min(length(p - vec2f(0.0, r)), length(p - r * vec2f(sin(end), cos(end))));
  }
  let ring = (1.0 - smoothstep(hw - aa, hw + aa, ring_d)) * step(0.001, draw);

  // The fill closes inward from the ring.
  let hole = (r + hw) * (1.0 - fill);
  let disc = (1.0 - smoothstep(r - aa, r + aa, d)) * smoothstep(hole - aa, hole + aa, d);

  var c = params.background;
  let halo = exp(-max(d - r, 0.0) * 14.0) * params.glow * (0.25 * fill + 0.45 * bump) * show;
  c = mix(c, params.accent, halo);
  // Faint track so the mark has a place before it draws.
  c = mix(c, params.accent, 0.14 * (1.0 - smoothstep(hw - aa, hw + aa, abs(d - r))));
  c = mix(c, params.accent, max(ring, disc) * show);

  let a = r * vec2f(-0.46, 0.02);
  let b = r * vec2f(-0.13, -0.32);
  let e = r * vec2f(0.48, 0.32);
  let first = length(b - a);
  let total = first + length(e - b);
  let len = mark * total;
  var td = segment(p, a, mix(a, b, min(len / first, 1.0)));
  if (len > first) {
    td = min(td, segment(p, b, mix(b, e, (len - first) / (total - first))));
  }
  let w = hw * 1.25;
  let line = (1.0 - smoothstep(w - aa, w + aa, td)) * step(0.001, mark);
  c = mix(c, params.tick, line * show);
  return vec4f(c, 1.0);
}
