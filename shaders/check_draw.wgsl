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
  // The build takes the first 0.46 of the loop and the finished mark holds until 0.9.
  // The offset puts t = 0 and t = 1 s (the still and the golden frame) inside the hold.
  let s = fract(frame.time / 3.0 + 0.52);
  let draw = smoothstep(0.0, 0.2, s);
  let fill = smoothstep(0.16, 0.28, s);
  let mark = smoothstep(0.27, 0.4, s);
  let bump = sin(PI * clamp((s - 0.34) / 0.12, 0.0, 1.0));
  let show = 1.0 - smoothstep(0.9, 0.985, s);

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
  // Less two pixels, so the hole is gone before it shrinks to a speck.
  let hole = (r + hw) * (1.0 - fill) - 2.0 * aa;
  let disc = (1.0 - smoothstep(r - aa, r + aa, d)) * smoothstep(hole - aa, hole + aa, d);

  var c = params.background;
  let halo = exp(-max(d - r, 0.0) * 14.0) * params.glow * (0.25 * fill + 0.45 * bump) * show;
  c = mix(c, params.accent, halo);
  // Faint track so the mark has a place before it draws.
  c = mix(c, params.accent, 0.2 * (1.0 - smoothstep(hw - aa, hw + aa, abs(d - r))));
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
  // The stroke grows from nothing, so the tick does not start as a full-width dot.
  let w = hw * 1.25 * smoothstep(0.0, 0.12, mark);
  let line = (1.0 - smoothstep(w - aa, w + aa, td)) * step(0.001, mark);
  c = mix(c, params.tick, line * show);
  return vec4f(c, 1.0);
}
