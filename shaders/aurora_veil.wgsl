// @shader name("Aurora Veil") tags(animated)
// @about("Curtains of green aurora with violet hems folding slowly over a dark horizon.")
// @serum tier(useful) category(background) period(12)
struct Params {
  // @color default(#050a1a) label("Night sky")
  sky: vec3f,
  // @color default(#3fd68f) label("Aurora")
  glow: vec3f,
  // @color default(#8a5bd6) label("Hem")
  hem: vec3f,
  // @range(0.2, 1.6) default(1.1) label("Brightness")
  brightness: f32,
  // @range(0.1, 0.6) default(0.32) label("Curtain height")
  height: f32,
  // @range(0, 1) default(0.65) label("Folding")
  fold: f32,
  // @range(0, 1) default(0.6) label("Rays")
  rays: f32,
  // @range(0, 1) default(0.5) label("Stars")
  stars: f32,
}

// One curtain: light above a wavy hem line. `drift` goes round a circle once per period,
// so every noise lookup returns to its start.
fn curtain(p: vec2f, id: f32, base: f32, drift: vec2f) -> vec3f {
  let x = p.x + params.fold * 0.3 * gnoise(vec2f(p.x * 2.1 + id * 11.0, id * 3.0) + drift);
  let line = base + 0.28 * gnoise(vec2f(x * 1.6 + id * 17.0, id) + drift * 0.7)
    + params.fold * 0.14 * gnoise(vec2f(x * 4.3 - id * 5.0, id * 9.0) - drift);
  let d = p.y - line;
  let tall = params.height * (0.6 + 0.8 * vnoise(vec2f(x * 3.0 + id * 2.0, 4.0) + drift));
  let body = smoothstep(-0.015, 0.025, d) * exp(-max(d, 0.0) / (0.55 * tall));
  let fine = vnoise(vec2f(x * 34.0 + id * 40.0, d * 1.5) + drift * 1.6);
  let broad = vnoise(vec2f(x * 11.0 - id * 20.0, id) - drift * 1.2);
  let streak = mix(1.0, 1.7 * fine * (0.4 + broad), params.rays);
  // Whole stretches of a curtain fade out, so the layers never read as stripes.
  let patchy = smoothstep(0.22, 0.75, vnoise(vec2f(x * 1.9 + id * 31.0, id * 2.0) + drift * 0.9));
  let tint = mix_oklab(params.hem, params.glow, smoothstep(0.0, 0.11, d));
  return tint * body * streak * patchy;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let turn = TAU * frame.time / 12.0;
  let drift = 0.45 * vec2f(cos(turn), sin(turn));

  var c = mix(params.sky * 1.9 + params.glow * 0.035, params.sky * 0.6, smoothstep(-0.4, 0.45, p.y));

  let cell = floor(px / (3.0 * frame.dpr));
  let star = hash22(cell);
  if (star.x > 0.985) {
    let centre = (cell + 0.5) * 3.0 * frame.dpr;
    let dist = length(px - centre) / frame.dpr;
    c += vec3f(0.7, 0.75, 0.85) * params.stars * star.y * (1.0 - smoothstep(0.3, 1.4, dist));
  }

  var light = curtain(p, 1.0, -0.1, drift) * 0.95;
  light += curtain(p, 2.0, 0.05, -drift.yx) * 0.6;
  light += curtain(p, 3.0, -0.2, drift.yx) * 0.45;
  light *= params.brightness;
  // Screen blend keeps overlapping curtains from clipping to white.
  c = 1.0 - (1.0 - c) * exp(-light);

  let ridge = -0.36 + 0.11 * gnoise(vec2f(p.x * 2.6, 2.0)) + 0.018 * gnoise(vec2f(p.x * 11.0, 7.0));
  let aa = 1.0 / frame.resolution.y;
  let haze = exp(-max(p.y - ridge, 0.0) / 0.06);
  c += params.glow * 0.09 * haze * params.brightness;
  let land = params.sky * 0.35;
  c = mix(c, land, 1.0 - smoothstep(-aa, aa, p.y - ridge));

  c += grain(px, 0.012);
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
