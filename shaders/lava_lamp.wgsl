// @shader name("Lava Lamp") tags(animated)
// @about("Soft wax blobs rising, merging and splitting inside a warm glowing column.")
// @serum tier(useful) category(background) period(12)
struct Params {
  // @color default(#160b1c) label("Room")
  room: vec3f,
  // @color default(#f2a552) label("Hot wax")
  hot: vec3f,
  // @color default(#b8365a) label("Cool wax")
  cool: vec3f,
  // @range(3, 9) default(7) @int label("Blobs")
  blobs: u32,
  // @range(0.6, 1.4) default(1) label("Blob size")
  size: f32,
  // @range(0, 1) default(0.55) label("Glow")
  glow: f32,
  // Whole round trips per 12 s period, so every value loops without a seam.
  // @range(1, 3) default(1) label("Speed")
  speed: u32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let edge = 1.0 / min(frame.resolution.x, frame.resolution.y);
  let t = fract(frame.time / 12.0 * f32(params.speed));

  // Wax resting at the floor and ceiling of the column, so blobs detach and rejoin.
  let low = vec2f(p.x * 0.32, p.y + 0.62);
  let high = vec2f(p.x * 0.4, p.y - 0.66);
  let low_d = dot(low, low);
  let high_d = dot(high, high);
  var field = 0.022 / low_d + 0.014 / high_d;
  var grad = -2.0 * 0.022 * vec2f(low.x * 0.32, low.y) / (low_d * low_d)
    - 2.0 * 0.014 * vec2f(high.x * 0.4, high.y) / (high_d * high_d);

  for (var i = 0u; i < params.blobs; i++) {
    let h = hash32(vec2f(f32(i), 3.0));
    let turn = TAU * (t + f32(i) * 0.618);
    let at = vec2f(
      (fract(f32(i) * 0.381 + 0.2) - 0.5) * 0.36 + 0.04 * sin(2.0 * turn + h.x * TAU),
      -0.4 * cos(turn) + (h.y - 0.5) * 0.08);
    let radius = (0.045 + 0.04 * h.z) * params.size;
    // Taller than wide while travelling fast, round at the turning points.
    let pull = 1.0 - 0.22 * abs(sin(turn));
    let v = (p - at) * vec2f(1.0, pull);
    let d2 = max(dot(v, v), 0.00001);
    field += radius * radius / d2;
    grad -= 2.0 * radius * radius * vec2f(v.x, v.y * pull) / (d2 * d2);
  }

  let dist = (field - 1.0) / max(length(grad), 0.001);
  // dist is only a distance near the surface; at a blob centre it falls to 0 and would punch a hole.
  let wax = max(smoothstep(-1.2 * edge, 1.2 * edge, dist), step(1.5, field));

  let column = exp(-p.x * p.x / 0.12);
  let heat = exp(-(p.y + 0.55) * 2.2);
  var back = mix(params.room, params.cool, 0.28 * column);
  back += params.hot * column * heat * 0.3 * params.glow;
  // Light spilling off the wax into the liquid around it.
  back += mix(params.cool, params.hot, clamp(0.5 - p.y, 0.0, 1.0))
    * smoothstep(0.25, 1.0, field) * 0.3 * params.glow;

  let height = smoothstep(-0.45, 0.45, p.y);
  let skin = mix_oklab(params.hot, params.cool, height);
  // 1 - 1/field rather than dist: dist falls back to 0 at each blob centre and would ring it.
  let core = clamp(1.0 - 1.0 / max(field, 1.0), 0.0, 1.0);
  var body = mix(skin * 0.82, skin + vec3f(0.16, 0.12, 0.05) * params.glow, core);
  let rim = 1.0 - smoothstep(1.0, 1.9, field);
  body += params.hot * rim * 0.22 * params.glow;

  let c = mix(back, body, wax) * (1.0 - 0.3 * smoothstep(0.35, 0.95, abs(p.x))) + grain(px, 0.012);
  return vec4f(c, 1.0);
}
