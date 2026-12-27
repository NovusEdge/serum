// @shader name("Dither Orb") tags(animated)
// @about("A turning sphere with a hard terminator and rim light in ordered dither.")
// @serum tier(showpiece) category(showpiece) period(8) interactive
struct Params {
  // @color default(#0c0c0f) label("Ink")
  ink: vec3f,
  // @color default(#ece8de) label("Paper")
  paper: vec3f,
  // @range(1, 8) step(1) default(2) unit("px") label("Pixel size")
  pixel: f32,
  // @enum(ordered, weave, grain) default(ordered) label("Dither")
  dither: u32,
  // @range(0.15, 0.45) default(0.36) label("Radius")
  radius: f32,
  // @range(0, 1) default(0.3) label("Surface relief")
  relief: f32,
  // @range(0, 1) default(0.9) label("Rim light")
  rim: f32,
  // Whole turns per 8 s period, so every speed loops without a seam.
  // @range(0, 3) default(1) label("Spin")
  spin: u32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let cell = max(1.0, floor(params.pixel * frame.dpr + 0.5));
  let id = floor(px / cell);
  let p = aspect_uv((id + 0.5) * cell);
  let turn = TAU * fract(frame.time / 8.0);
  let q = p / params.radius;
  let d = length(q);
  if (d >= 1.0) { return vec4f(params.ink, 1.0); }

  let away = (frame.pointer - 0.5) * frame.resolution / min(frame.resolution.x, frame.resolution.y);
  let push = clamp(vec2f(away.x, -away.y) * 2.5, vec2f(-1.4), vec2f(1.4));
  let light = normalize(vec3f(
    -0.72 + push.x + 0.12 * cos(turn),
    0.48 + push.y + 0.12 * sin(turn),
    0.42));

  let n = vec3f(q, sqrt(1.0 - d * d));
  let swung = rot2(n.xz, TAU * fract(frame.time / 8.0 * f32(params.spin)));
  let land = vec3f(swung.x, n.y, swung.y);
  let bumps = gnoise3(land * 2.8) + 0.5 * gnoise3(land * 6.0 + vec3f(9.0));
  let lit = smoothstep(0.0, 1.0, dot(n, light));
  let shine = pow(max(dot(reflect(-light, n), vec3f(0.0, 0.0, 1.0)), 0.0), 24.0);
  // Relief scales the light, so the night side stays solid ink.
  var v = lit * (0.95 + params.relief * bumps * 1.5) + 0.5 * shine;

  // The rim faces away from the lamp and draws the silhouette where the night side has none.
  let facing = smoothstep(-0.15, 0.55, dot(q, -light.xy));
  let edge = 1.0 - d < 1.5 * cell / (min(frame.resolution.x, frame.resolution.y) * params.radius);
  var halo = smoothstep(0.82, 1.0, d) * 0.45;
  if (edge) { halo = 1.0; }
  v = max(v, params.rim * facing * halo);

  var threshold = bayer8(id);
  if (params.dither == 1u) { threshold = ign(id); }
  if (params.dither == 2u) { threshold = hash12(id); }
  return vec4f(select(params.ink, params.paper, v > threshold), 1.0);
}
