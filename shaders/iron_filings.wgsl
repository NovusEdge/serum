// @shader name("Iron Filings") tags(animated)
// @about("Iron filings on cream paper tracing the field of two magnet poles, one following the pointer.")
// @serum tier(showpiece) category(showpiece) period(6) interactive
struct Params {
  // @color default(#efe6d2) label("Paper")
  paper: vec3f,
  // @color default(#25221f) label("Iron")
  iron: vec3f,
  // @range(24, 90) default(48) label("Filings")
  density: f32,
  // @range(0.5, 1.6) default(1.4) label("Length")
  size: f32,
  // @range(0.12, 0.7) default(0.36) label("Pole spacing")
  spacing: f32,
  // @range(6, 48) default(22) @int label("Field lines")
  lines: f32,
  // @range(0, 1) default(0.5) label("Tremor")
  tremor: f32,
  // @bool default(false) label("Like poles")
  repel: u32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 6.0);
  let p = aspect_uv(px);
  let north = vec2f(-params.spacing, 0.0);
  // The pole sits exactly under the cursor; offline renders hold the pointer at the centre.
  let south = aspect_uv(frame.pointer * frame.resolution);
  let polarity = select(-1.0, 1.0, params.repel == 1u);

  let grid = p * params.density;
  let base = floor(grid);
  // One device pixel in cell units.
  let aa = params.density / frame.resolution.y;
  var cover = 0.0;
  // A filing reaches at most 1.15 cells from its cell centre, so 3x3 neighbours cover it.
  for (var j = -1; j <= 1; j++) {
    for (var i = -1; i <= 1; i++) {
      let id = base + vec2f(f32(i), f32(j));
      let rnd = hash32(id + 517.0);
      let centre = id + 0.5 + (rnd.xy - 0.5) * 0.7;
      let w = centre / params.density;
      let a = w - north;
      let b = w - south;
      let ra = max(dot(a, a), 0.0004);
      let rb = max(dot(b, b), 0.0004);
      let field = a / ra + polarity * b / rb;
      let strength = length(field);
      if strength < 0.0001 { continue; }

      // Level sets of this angle are the field lines, so filings bunch into chains along them.
      // The integer line count hides the atan2 branch cut.
      let stream = atan2(a.y, a.x) + polarity * atan2(b.y, b.x);
      let chain = 0.5 + 0.5 * cos(stream * floor(params.lines));
      let potential = 0.5 * (log(ra) - polarity * log(rb));
      let pulse = cos(potential * 4.0 - TAU * t);

      let shake = params.tremor * (0.22 + 0.1 * pulse) * sin(TAU * (2.0 * t + rnd.z));
      let dir = rot2(field / strength, shake + (rnd.z - 0.5) * 0.25);
      let near = clamp(0.62 + 0.28 * log(strength), 0.2, 1.0);
      let half_len = 0.55 * params.size * (0.55 + 0.45 * near) * (0.8 + 0.4 * rnd.x);
      let rel = grid - centre;
      let along = clamp(dot(rel, dir), -half_len, half_len);
      let width = 0.17 * (1.0 - 0.6 * abs(along) / half_len);
      let d = length(rel - dir * along);
      let ink = (1.0 - smoothstep(width - 0.5 * aa, width + 0.5 * aa, d))
        * clamp(near * (0.45 + 0.75 * chain) * (1.0 + 0.18 * params.tremor * pulse), 0.0, 1.0);
      cover = 1.0 - (1.0 - cover) * (1.0 - ink);
    }
  }

  let tooth = fbm(p * 90.0, 3) - 0.5;
  let vignette = 1.0 - 0.18 * dot(p, p);
  var c = params.paper * (vignette + 0.07 * tooth);
  c = mix_oklab(c, params.iron, cover);

  let rn = length(p - north);
  let rs = length(p - south);
  let soft = 1.5 / frame.resolution.y;
  let cap = 1.0 - smoothstep(0.034 - soft, 0.034 + soft, min(rn, rs));
  let tint = select(vec3f(0.19, 0.29, 0.42), vec3f(0.62, 0.2, 0.15), rn < rs || params.repel == 1u);
  let dome = 1.0 + 0.35 * clamp(1.0 - min(rn, rs) / 0.034, 0.0, 1.0);
  c = mix(c, tint * dome, cap);
  return vec4f(c + grain(px, 0.015), 1.0);
}
