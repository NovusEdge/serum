// @shader name("Gradient Border") tags(animated)
// @about("A rounded card whose conic gradient border turns slowly, casting a soft glow.")
// @serum tier(useful) category(ui) period(6)
struct Params {
  // @color default(#0b0d12) label("Surface")
  surface: vec3f,
  // @color default(#13161e) label("Card")
  card: vec3f,
  // @color default(#6ea8ff) label("First")
  first: vec3f,
  // @color default(#a57cf0) label("Second")
  second: vec3f,
  // @color default(#2b3a5c) label("Third")
  third: vec3f,
  // @range(0, 0.2) default(0.07) label("Corner radius")
  radius: f32,
  // @range(0.003, 0.03) default(0.008) label("Border width")
  width: f32,
  // @range(0, 1) default(0.5) label("Glow")
  glow: f32,
  // Whole turns per 6 s period, so every value loops without a seam.
  // @range(1, 3) default(1) label("Speed")
  speed: u32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let short_side = min(frame.resolution.x, frame.resolution.y);
  let edge = 1.0 / short_side;
  let half_view = 0.5 * frame.resolution / short_side;
  let box_half = min(vec2f(0.55, 0.28), half_view - 0.12);
  let d = sd_round_box(p, box_half, params.radius);

  let turn = fract(frame.time / 6.0 * f32(params.speed));
  let k = fract(atan2(p.y, p.x) / TAU + turn + 0.1) * 3.0;
  var tint = mix_oklab(params.first, params.second, smoothstep(0.0, 1.0, k));
  if (k >= 2.0) {
    tint = mix_oklab(params.third, params.first, smoothstep(0.0, 1.0, k - 2.0));
  } else if (k >= 1.0) {
    tint = mix_oklab(params.second, params.third, smoothstep(0.0, 1.0, k - 1.0));
  }

  let fill = 1.0 - smoothstep(-edge, edge, d);
  var c = mix(params.surface, params.card, fill);
  let out_d = max(d, 0.0);
  let halo = 0.55 * exp(-out_d / 0.035) + 0.25 * exp(-out_d / 0.13);
  c += tint * halo * params.glow * (1.0 - fill);
  c += tint * exp(min(d, 0.0) / 0.04) * 0.18 * params.glow * fill;

  let half_width = params.width * 0.5;
  let ring = 1.0 - smoothstep(half_width - edge, half_width + edge, abs(d));
  c = mix(c, tint, ring);
  return vec4f(c + grain(px, 0.006), 1.0);
}
