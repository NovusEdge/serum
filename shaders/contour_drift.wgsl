// @shader name("Contour Drift") tags(animated)
// @about("Thin topographic contour lines slowly shifting over a dark ground.")
// @serum tier(useful) category(background) period(8)
struct Params {
  // @color default(#0f141b) label("Ground")
  ground: vec3f,
  // @color default(#3d5566) label("Line")
  line: vec3f,
  // @range(4, 24) default(11) label("Contour levels")
  levels: f32,
  // @range(0.5, 4) default(1.6) label("Terrain scale")
  scale: f32,
  // @range(0.5, 3) default(1.1) unit("px") label("Line width")
  width: f32,
  // @range(0, 1) default(0.5) label("Index lines")
  index: f32,
  // @range(0, 1) default(0.4) label("Drift")
  drift: f32,
}

// The two layers circle in opposite directions, so the terrain changes shape
// instead of sliding, and returns exactly after one period.
fn height(p: vec2f, orbit: vec2f) -> f32 {
  return fbm(p + orbit, 3) + 0.5 * gnoise(p * 1.3 + vec2f(31.7, 4.2) - orbit.yx);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px) * params.scale + vec2f(3.1, 7.4);
  let a = TAU * fract(frame.time / 8.0);
  let orbit = vec2f(cos(a), sin(a)) * params.drift * 0.35;
  let e = params.scale / min(frame.resolution.x, frame.resolution.y);
  let h = height(p, orbit);
  // No derivatives in the subset, so the per-pixel slope is a finite difference.
  let slope = vec2f(height(p + vec2f(e, 0.0), orbit) - h, height(p + vec2f(0.0, e), orbit) - h);
  let v = h * params.levels;
  let dist = abs(fract(v + 0.5) - 0.5) / max(length(slope) * params.levels, 0.0001);
  // Every fifth contour is an index line: brighter and wider, as on survey maps.
  let level = i32(floor(v + 0.5));
  let is_index = level % 5 == 0;
  let half = 0.5 * params.width * frame.dpr * select(1.0, 1.0 + 0.6 * params.index, is_index);
  let cover = 1.0 - smoothstep(half - 0.5, half + 0.5, dist);
  let strength = select(1.0 - 0.45 * params.index, 1.0, is_index);
  let c = mix(params.ground, params.line, cover * strength) + grain(px, 0.008);
  return vec4f(c, 1.0);
}
