// @shader name("Paper Fiber")
// @about("Warm uncoated paper with faint fibres, specks and gentle tooth.")
// @serum tier(useful) category(texture)
struct Params {
  // @color default(#f1eadc) label("Paper")
  paper: vec3f,
  // @color default(#8d7a62) label("Fibre")
  fiber: vec3f,
  // @range(0, 1) default(0.55) label("Fibre amount")
  amount: f32,
  // @range(10, 60) default(24) unit("px") label("Fibre length")
  span: f32,
  // @range(0, 1) default(0.3) label("Specks")
  specks: f32,
  // @range(0, 1) default(0.5) label("Tooth")
  tooth: f32,
  // @range(0, 1) default(0.4) label("Cloudiness")
  cloud: f32,
}

// One bent hair-thin fibre per cell at q (cell units); x = dark coverage, y = pale coverage.
fn fibres(q: vec2f, salt: f32, unit: f32) -> vec2f {
  let cell = floor(q);
  var cover = vec2f(0.0);
  for (var j = -1; j <= 1; j++) {
    for (var i = -1; i <= 1; i++) {
      let id = cell + vec2f(f32(i), f32(j));
      let k = hash32(id + salt + 71.0);
      if (k.x > params.amount) { continue; }
      let h = hash32(id + salt);
      var d = rot2(q - id - h.xy, h.z * TAU);
      d.y += (k.y - 0.5) * 1.4 * d.x * d.x;
      let half = 0.25 + 0.35 * k.z;
      let dist = length(vec2f(max(abs(d.x) - half, 0.0), d.y)) * unit;
      // Ends taper off.
      let line = (1.0 - smoothstep(0.1, 1.1, dist)) * (1.0 - 0.7 * smoothstep(half * 0.4, half + 0.05, abs(d.x)));
      if (fract(k.x * 29.0) < 0.3) { cover.y = max(cover.y, line); }
      else { cover.x = max(cover.x, line * (0.4 + 0.6 * k.y)); }
    }
  }
  return cover;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = (px - 0.5 * frame.resolution) / frame.dpr;
  var c = params.paper * (1.0 + params.cloud * (0.05 * gnoise(p / 70.0) + 0.03 * gnoise(p / 19.0 + 3.0)));
  // Tooth is a height field lit from the top left.
  let h = vnoise(p / 2.0);
  let hl = vnoise((p + vec2f(1.0, 1.0)) / 2.0);
  c *= 1.0 + params.tooth * (0.11 * (hl - h) + 0.025 * (vnoise(p / 5.0 + 9.0) - 0.5));
  let a = fibres(p / params.span, 5.0, params.span);
  let b = fibres(p / (params.span * 0.6) + 0.5, 131.0, params.span * 0.6);
  c = mix(c, params.fiber, 0.42 * max(a.x, 0.7 * b.x));
  c = mix(c, vec3f(1.0), 0.45 * max(a.y, b.y));
  let id = floor(p / 13.0);
  let s = hash32(id);
  if (s.z < 0.3 * params.specks) {
    let at = (id + 0.15 + 0.7 * s.xy) * 13.0;
    let radius = 0.4 + 1.1 * hash12(id + 17.0);
    let speck = 1.0 - smoothstep(radius - 0.5, radius + 0.7, length(p - at));
    c = mix(c, params.fiber * 0.55, 0.55 * speck);
  }
  c += vec3f(grain(px, 0.012 + 0.012 * params.tooth));
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
