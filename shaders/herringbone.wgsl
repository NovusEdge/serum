// @shader name("Herringbone")
// @about("Herringbone parquet of thin planks, each a slightly different tone of oak.")
// @serum tier(useful) category(pattern)
struct Params {
  // @color default(#8c6a4b) label("Dark wood")
  dark: vec3f,
  // @color default(#b08a64) label("Light wood")
  light: vec3f,
  // @color default(#4a3525) label("Groove")
  groove: vec3f,
  // @range(6, 48) default(14) unit("px") label("Plank width")
  width: f32,
  // @int @range(2, 8) default(4) label("Plank ratio")
  ratio: u32,
  // @range(0, 3) default(1) unit("px") label("Groove width")
  gap: f32,
  // @range(0, 1) default(0.45) label("Wood grain")
  wood_grain: f32,
  // @range(0, 90) default(45) label("Lay angle")
  angle: f32,
  // @seed default(5) label("Tones")
  tone_seed: f32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let unit = params.width * frame.dpr;
  let p = rot2(px - 0.5 * frame.resolution, radians(params.angle)) / unit;
  let cell = vec2i(floor(p));
  let f = fract(p);
  let n = i32(params.ratio);
  let span = 2 * n;
  let k = ((cell.x - cell.y) % span + span) % span;

  // A staircase of n cells along x is a flat plank, the next n along the diagonal stand upright.
  var along = 0.0;
  var across = 0.0;
  var origin = cell;
  var upright = 0.0;
  if (k < n) {
    along = f32(k) + f.x;
    across = f.y;
    origin.x -= k;
  } else {
    let row = span - 1 - k;
    along = f32(row) + f.y;
    across = f.x;
    origin.y -= row;
    upright = 1.0;
  }

  let id = vec2f(origin) + params.tone_seed * vec2f(37.0, 91.0);
  let h = hash22(id);
  var wood = mix_oklab(params.dark, params.light, clamp(h.x * 0.8 + upright * 0.2, 0.0, 1.0));
  let streak = vnoise(vec2f(along * 0.7 + h.y * 40.0, across * 5.0 + h.x * 40.0)) - 0.5;
  let fine = vnoise(vec2f(along * 1.6 + h.x * 17.0, across * 9.0)) - 0.5;
  wood *= 1.0 + params.wood_grain * (0.22 * streak + 0.1 * fine);

  let edge = min(min(across, 1.0 - across), min(along, f32(n) - along)) * unit;
  let half_gap = 0.5 * params.gap * frame.dpr;
  let inside = smoothstep(half_gap - 0.5, half_gap + 0.5, edge);
  let c = mix(params.groove, wood, mix(1.0, inside, min(params.gap, 1.0)));
  return vec4f(c + grain(px, 0.015), 1.0);
}
