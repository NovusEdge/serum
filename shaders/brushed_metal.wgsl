// @shader name("Brushed Metal")
// @about("Fine directional steel streaks under a broad soft highlight.")
// @serum tier(useful) category(texture)
struct Params {
  // @color default(#8b9096) label("Steel")
  steel: vec3f,
  // @color default(#dfe3e8) label("Highlight")
  shine: vec3f,
  // @angle default(0) label("Brush direction")
  angle: f32,
  // @range(1.2, 6) default(1.6) unit("px") label("Streak width")
  width: f32,
  // @range(20, 400) default(160) unit("px") label("Streak length")
  run: f32,
  // @range(0, 1) default(0.5) label("Brushing depth")
  depth: f32,
  // @range(-0.5, 0.5) default(-0.1) label("Highlight position")
  spot: f32,
  // @range(0.1, 1) default(0.4) label("Highlight width")
  spread: f32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let q = rot2(px - 0.5 * frame.resolution, params.angle) / frame.dpr;
  let w = params.width;
  let l = params.run;
  // Each scratch row is offset so the ends of neighbouring streaks do not line up.
  let fine = vnoise(vec2f(q.x / l + 37.0 * hash11(floor(q.y / w)), q.y / w)) - 0.5;
  let mid = vnoise(vec2f(q.x / (l * 2.3) + 11.0, q.y / (w * 2.7))) - 0.5;
  let broad = vnoise(vec2f(q.x / (l * 4.0) + 5.0, q.y / (w * 9.0))) - 0.5;
  let streak = fine * 0.55 + mid * 0.3 + broad * 0.3;
  // The highlight lies across the brushing, as anisotropic reflection does.
  let p = rot2(aspect_uv(px), -params.angle);
  let d = (p.x - params.spot + 0.12 * p.y + streak * 0.08) / params.spread;
  let glow = exp(-2.5 * d * d);
  let d2 = (p.x - params.spot - 0.85) / (params.spread * 0.7);
  let lit = clamp(glow + 0.35 * exp(-2.5 * d2 * d2), 0.0, 1.0);
  var c = mix_oklab(params.steel * (0.82 + 0.12 * p.y), params.shine, lit * 0.85);
  c *= 1.0 + streak * params.depth * (0.35 + 0.25 * lit);
  c += vec3f(grain(px, 0.015));
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
