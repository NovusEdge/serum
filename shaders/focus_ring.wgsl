// @shader name("Focus Ring") tags(animated)
// @about("A rounded card outline with a glow travelling around its border, for focus and selection.")
// @serum tier(useful) category(ui) period(3)
struct Params {
  // @color default(#101218) label("Background")
  background: vec3f,
  // @color default(#191d26) label("Card")
  card: vec3f,
  // @color default(#7aa2ff) label("Glow")
  accent: vec3f,
  // @range(0.3, 0.8) default(0.6) label("Half width")
  span: f32,
  // @range(0.02, 0.16) default(0.07) label("Corner radius")
  corner: f32,
  // @range(0.002, 0.012) default(0.004) label("Line width")
  line: f32,
  // @range(0.01, 0.08) default(0.032) label("Glow spread")
  spread: f32,
  // @range(0.1, 0.9) default(0.45) label("Tail length")
  tail: f32,
  // Whole laps per 3 s period, so every value loops without a seam.
  // @range(1, 3) default(1) label("Speed")
  speed: u32,
}

// Clockwise distance along the border from the top centre. `a` is the straight half-lengths.
fn border_at(p: vec2f, a: vec2f, r: f32) -> f32 {
  let q = abs(p) - a;
  let quarter = a.x + a.y + 0.5 * PI * r;
  var s = 0.0;
  if (q.x > 0.0 && q.y > 0.0) {
    s = a.x + r * atan2(q.x, q.y);
  } else if (q.y > q.x) {
    s = min(abs(p.x), a.x);
  } else {
    s = quarter - min(abs(p.y), a.y);
  }
  if (p.x >= 0.0) {
    if (p.y >= 0.0) {
      return s;
    }
    return 2.0 * quarter - s;
  }
  if (p.y < 0.0) {
    return 2.0 * quarter + s;
  }
  return 4.0 * quarter - s;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let edge = 1.0 / min(frame.resolution.x, frame.resolution.y);
  let half = vec2f(params.span, 0.17);
  let r = params.corner;
  let a = half - r;
  let d = sd_round_box(p, half, r);
  let length_all = 4.0 * (a.x + a.y + 0.5 * PI * r);

  let head = fract(frame.time / 3.0 * f32(params.speed) + 0.08);
  let behind = fract(head - border_at(p, a, r) / length_all);
  let fade = clamp(1.0 - behind / params.tail, 0.0, 1.0);
  // The short lead softens the front of the comet.
  let lead = exp(-(1.0 - behind) * length_all / (3.0 * params.spread));
  let comet = max(fade * fade, lead);

  let inside = 1.0 - smoothstep(-edge, edge, d);
  var col = mix(params.background, params.card, inside);
  let text = sd_round_box(p - vec2f(-half.x + 0.23, 0.0), vec2f(0.16, 0.018), 0.018);
  col = mix(col, params.card + 0.1, 1.0 - smoothstep(-edge, edge, text));
  let caret = sd_round_box(p - vec2f(-half.x + 0.43, 0.0), vec2f(0.003, 0.045), 0.003);
  col = mix(col, params.accent, 1.0 - smoothstep(-edge, edge, caret));

  let stroke = 1.0 - smoothstep(params.line - edge, params.line + edge, abs(d));
  col = mix(col, params.accent, stroke * (0.3 + 0.7 * comet));
  // Inward glow is tighter so it dies before the corner diagonals, where border_at jumps.
  let width = select(min(params.spread, 0.3 * r), params.spread, d > 0.0);
  col += params.accent * comet * exp(-abs(d) / width) * 0.55;
  col = mix(col, vec3f(1.0), stroke * comet * comet * 0.5);
  col += (ign(px) - 0.5) / 255.0;
  return vec4f(clamp(col, vec3f(0.0), vec3f(1.0)), 1.0);
}
